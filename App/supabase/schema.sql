-- ============================================================================
-- MINHA ESTANTE v1.0 — SCHEMA DO BANCO DE DADOS & ROW LEVEL SECURITY (RLS)
-- ============================================================================

-- 1. EXTENSÕES
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- 2. TABELA DE PERFIS (Vinculada ao Supabase Auth)
CREATE TABLE public.profiles (
  id UUID REFERENCES auth.users(id) ON DELETE CASCADE PRIMARY KEY,
  username TEXT UNIQUE NOT NULL,
  display_name TEXT,
  avatar_url TEXT,
  bio TEXT,
  role TEXT NOT NULL DEFAULT 'user' CHECK (role IN ('user', 'admin')),
  visibility TEXT NOT NULL DEFAULT 'publico' CHECK (visibility IN ('publico', 'amigos', 'privado')),
  is_banned BOOLEAN NOT NULL DEFAULT FALSE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Gatilho: Cria perfil automaticamente quando um usuário se cadastra
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
  INSERT INTO public.profiles (id, username, display_name)
  VALUES (
    NEW.id,
    COALESCE(NEW.raw_user_meta_data->>'username', 'user_' || substr(NEW.id::text, 1, 8)),
    COALESCE(NEW.raw_user_meta_data->>'display_name', 'Leitor')
  );
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE PROCEDURE public.handle_new_user();

-- 3. TABELA DE ITENS DA ESTANTE (media_items)
CREATE TABLE public.media_items (
  id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
  user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,
  external_id TEXT, -- ID do TMDB, AniList ou OpenLibrary
  title TEXT NOT NULL,
  original_title TEXT,
  category TEXT NOT NULL CHECK (category IN ('livros', 'series', 'filmes', 'animes', 'mangas', 'jogos')),
  status TEXT NOT NULL CHECK (status IN ('quero_conhecer', 'em_andamento', 'pausado', 'concluido', 'abandonado')),
  rating NUMERIC(2,1) CHECK (rating >= 0 AND rating <= 5),
  cover_url TEXT,
  year INTEGER,
  creator TEXT,
  synopsis TEXT,
  notes TEXT,
  is_favorite BOOLEAN NOT NULL DEFAULT FALSE,
  progress JSONB DEFAULT '{}'::jsonb,
  started_at DATE,
  finished_at DATE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  deleted_at TIMESTAMPTZ DEFAULT NULL -- Lixeira (LGPD)
);

-- 4. TABELA DE LISTAS PERSONALIZADAS
CREATE TABLE public.custom_lists (
  id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
  user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,
  name TEXT NOT NULL,
  description TEXT,
  visibility TEXT NOT NULL DEFAULT 'publico' CHECK (visibility IN ('publico', 'amigos', 'privado')),
  item_ids UUID[] DEFAULT '{}',
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  deleted_at TIMESTAMPTZ DEFAULT NULL
);

-- 5. TABELA DE AMIZADES
CREATE TABLE public.friendships (
  id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
  requester_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,
  addressee_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,
  status TEXT NOT NULL DEFAULT 'pendente' CHECK (status IN ('pendente', 'aceito', 'bloqueado')),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE(requester_id, addressee_id)
);

-- 6. TABELAS DE CLUBES, MEMBROS E INDICAÇÕES
CREATE TABLE public.clubs (
  id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
  owner_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,
  name TEXT NOT NULL,
  description TEXT,
  category TEXT NOT NULL CHECK (category IN ('livros', 'series', 'filmes', 'animes', 'mangas', 'jogos', 'misto')),
  visibility TEXT NOT NULL DEFAULT 'publico' CHECK (visibility IN ('publico', 'privado')),
  current_title TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  deleted_at TIMESTAMPTZ DEFAULT NULL
);

CREATE TABLE public.club_members (
  club_id UUID REFERENCES public.clubs(id) ON DELETE CASCADE NOT NULL,
  user_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,
  nickname TEXT,
  role TEXT NOT NULL DEFAULT 'membro' CHECK (role IN ('dono', 'membro')),
  score NUMERIC(5,2) NOT NULL DEFAULT 0,
  score_reached_at TIMESTAMPTZ NOT NULL DEFAULT NOW(), -- Critério de desempate
  joined_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  PRIMARY KEY (club_id, user_id)
);

CREATE TABLE public.club_suggestions (
  id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
  club_id UUID REFERENCES public.clubs(id) ON DELETE CASCADE NOT NULL,
  suggested_by UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,
  title TEXT NOT NULL,
  category TEXT NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 7. TABELA DE COMENTÁRIOS (Com Modo Spoiler v0.20)
CREATE TABLE public.comments (
  id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
  author_id UUID REFERENCES public.profiles(id) ON DELETE CASCADE NOT NULL,
  target_type TEXT NOT NULL CHECK (target_type IN ('item', 'lista', 'clube', 'feed')),
  target_id UUID NOT NULL,
  content TEXT NOT NULL,
  has_spoiler BOOLEAN NOT NULL DEFAULT FALSE,
  spoiler_title TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  deleted_at TIMESTAMPTZ DEFAULT NULL
);

-- 8. TABELA DE FEEDBACKS E DENÚNCIAS (Painel Admin)
CREATE TABLE public.feedbacks (
  id UUID DEFAULT uuid_generate_v4() PRIMARY KEY,
  user_id UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
  type TEXT NOT NULL DEFAULT 'feedback' CHECK (type IN ('feedback', 'denuncia')),
  message TEXT NOT NULL,
  admin_reply TEXT,
  status TEXT NOT NULL DEFAULT 'pendente' CHECK (status IN ('pendente', 'respondido', 'arquivado')),
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ============================================================================
-- SEGURANÇA: ATIVAÇÃO DO ROW LEVEL SECURITY (RLS) E POLÍTICAS DE ACESSO
-- ============================================================================

ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.media_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.custom_lists ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.friendships ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.clubs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.club_members ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.club_suggestions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.comments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.feedbacks ENABLE ROW LEVEL SECURITY;

-- Função auxiliar para checar se o usuário logado é Admin
CREATE OR REPLACE FUNCTION public.is_admin()
RETURNS BOOLEAN AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.profiles WHERE id = auth.uid() AND role = 'admin'
  );
$$ LANGUAGE sql SECURITY DEFINER;

-- POLÍTICAS: PROFILES
CREATE POLICY "Perfis publicos visiveis para logados" ON public.profiles
  FOR SELECT TO authenticated USING (visibility = 'publico' OR id = auth.uid() OR public.is_admin());

CREATE POLICY "Usuario edita proprio perfil sem alterar role" ON public.profiles
  FOR UPDATE TO authenticated
  USING (id = auth.uid() OR public.is_admin())
  WITH CHECK (
    (id = auth.uid() AND role = (SELECT role FROM public.profiles WHERE id = auth.uid()))
    OR public.is_admin()
  );

-- POLÍTICAS: MEDIA_ITEMS (Cada usuário gerencia apenas sua estante)
CREATE POLICY "Leitura de itens conforme privacidade ou dono" ON public.media_items
  FOR SELECT TO authenticated USING (user_id = auth.uid() OR public.is_admin());

CREATE POLICY "Usuario gerencia seus proprios itens" ON public.media_items
  FOR ALL TO authenticated USING (user_id = auth.uid()) WITH CHECK (user_id = auth.uid());

-- POLÍTICAS: CUSTOM_LISTS
CREATE POLICY "Leitura de listas" ON public.custom_lists
  FOR SELECT TO authenticated USING (visibility = 'publico' OR user_id = auth.uid() OR public.is_admin());

CREATE POLICY "Usuario gerencia suas proprias listas" ON public.custom_lists
  FOR ALL TO authenticated USING (user_id = auth.uid()) WITH CHECK (user_id = auth.uid());

-- POLÍTICAS: CLUBS E CLUB_MEMBERS
CREATE POLICY "Clubes publicos ou membros veem clube" ON public.clubs
  FOR SELECT TO authenticated USING (
    visibility = 'publico' OR owner_id = auth.uid() OR public.is_admin()
    OR EXISTS (SELECT 1 FROM public.club_members WHERE club_id = id AND user_id = auth.uid())
  );

CREATE POLICY "Usuario cria clube e dono edita" ON public.clubs
  FOR ALL TO authenticated USING (owner_id = auth.uid() OR public.is_admin()) WITH CHECK (owner_id = auth.uid());

CREATE POLICY "Membros visiveis no clube" ON public.club_members
  FOR SELECT TO authenticated USING (TRUE);

CREATE POLICY "Entrar ou atualizar proprio apelido no clube" ON public.club_members
  FOR ALL TO authenticated USING (user_id = auth.uid() OR public.is_admin());

-- POLÍTICA CRÍTICA: INDICAÇÕES NO CLUBE (Regra v0.20: comum vê só a sua; dono vê todas)
CREATE POLICY "Visibilidade restrita de indicacoes no clube" ON public.club_suggestions
  FOR SELECT TO authenticated USING (
    suggested_by = auth.uid()
    OR public.is_admin()
    OR EXISTS (SELECT 1 FROM public.clubs WHERE id = club_id AND owner_id = auth.uid())
  );

CREATE POLICY "Membro pode indicar titulo" ON public.club_suggestions
  FOR INSERT TO authenticated WITH CHECK (suggested_by = auth.uid());

-- POLÍTICAS: COMMENTS
CREATE POLICY "Comentarios visiveis para autenticados" ON public.comments
  FOR SELECT TO authenticated USING (deleted_at IS NULL OR author_id = auth.uid() OR public.is_admin());

CREATE POLICY "Autor gerencia proprio comentario" ON public.comments
  FOR ALL TO authenticated USING (author_id = auth.uid() OR public.is_admin()) WITH CHECK (author_id = auth.uid());

-- POLÍTICAS: FEEDBACKS
CREATE POLICY "Usuario envia feedback" ON public.feedbacks
  FOR INSERT TO authenticated WITH CHECK (user_id = auth.uid());

CREATE POLICY "Apenas autor ou admin le e responde feedback" ON public.feedbacks
  FOR SELECT TO authenticated USING (user_id = auth.uid() OR public.is_admin());

