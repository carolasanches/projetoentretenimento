📚 Minha Estante

Plataforma web moderna e colaborativa para organização pessoal e social de livros, séries, filmes, animes, mangás e jogos. Permite catalogar obras, acompanhar progresso, criar listas personalizadas, participar de clubes de leitura/exibição com rankings e interagir com amigos com proteção nativa contra spoilers.
🔗 Ambiente de Demonstração: minha-estante.sanches-carolina.workers.dev

🏗️ Arquitetura e Stack Tecnológica

O projeto foi desenhado sob uma arquitetura Cloud-Native Serverless, operando 100% na nuvem com foco em segurança (Security by Design), conformidade com a LGPD e custo zero de infraestrutura.

Frontend

• React 19 & TypeScript: Componentização modular e tipagem estrita.
• Vite: Build tool de alta performance.
• Tailwind CSS v4: Estilização responsiva (Mobile-First) com suporte a temas Claro e Escuro.
• Zustand & React Router: Gerenciamento de estado global e navegação SPA.
• Zod: Validação e sanitização de schemas e formulários no cliente.
• Lucide React, Recharts & Framer Motion: Iconografia, gráficos de estatísticas e transições.

Backend, Banco de Dados e Segurança (BaaS)

• Supabase (PostgreSQL — Região São Paulo): Banco de dados relacional com schema versionado (Database-as-Code em App/supabase/schema.sql).
• Row Level Security (RLS): Controle de acesso granular em 100% das tabelas diretamente no PostgreSQL (garantindo isolamento de dados privados, regras de visibilidade de clubes e prevenção contra escalonamento de privilégios).
• Supabase Auth & Triggers (PL/pgSQL): Autenticação JWT e criação automatizada de perfis no cadastro.
• Supabase Edge Functions: Camada serverless intermediária para consumo seguro de APIs externas (TMDB, AniList e Open Library) sem exposição de chaves no frontend.

DevOps & Infraestrutura

• Cloudflare Workers & Pages: Hospedagem global em Edge Network com HTTPS automático e CI/CD integrado ao GitHub.
• GitHub & Conventional Commits: Fluxo de versionamento padronizado (feat:, fix:, chore:, security:, docs:).

📂 Estrutura do Repositório

Mostrar código
Baixar SVG do diagrama

🚀 Como Executar Localmente


Pré-requisitos

• Node.js (v20+)
• Conta gratuita no Supabase

Passo a passo

1. Clone o repositório:bash
git clone https://github.com/carolasanches/projetoentretenimento.git
cd projetoentretenimento/App
Use o código com cuidado.
2. Instale as dependências:bash
npm install
Use o código com cuidado.
3. Configure as variáveis de ambiente:
Crie um arquivo .env.local dentro da pasta App/ com as credenciais públicas do seu projeto Supabase:env
VITE_SUPABASE_URL=sua_url_do_projeto_supabase
VITE_SUPABASE_ANON_KEY=sua_chave_publishable_supabase
Use o código com cuidado.
4. Inicie o servidor de desenvolvimento:bash
npm run dev
Use o código com cuidado.

🛡️ Segurança e Privacidade (LGPD)

• Controle de Acesso no Banco: Nenhuma regra crítica depende apenas do frontend; todas as permissões de leitura, escrita, moderação e administração são validadas pelo PostgreSQL via RLS.
• Proteção contra Spoilers: Sistema nativo de ocultação de comentários marcados com spoiler (blur sob demanda).
• Direito ao Esquecimento: Fluxo de Lixeira com expurgo programado e opção de exclusão definitiva de conta e dados pessoais.

🗺️ Roadmap

• [x] Estruturação da base React + TypeScript + Tailwind CSS v4
• [x] Pipeline de Deploy Contínuo (CI/CD) na Cloudflare
• [x] Modelagem relacional PostgreSQL e políticas RLS no Supabase
• [ ] Integração com APIs externas via Supabase Edge Functions (TMDB, AniList, Open Library)
• [ ] Migração completa da interface (Estante, Clubes, Amigos, Feed e Admin) — Lançamento v1.0
• [ ] Importação multi-plataforma (CSV Letterboxd, Goodreads, Skoob e ZIP TV Time) — v1.1
• [ ] Empacotamento Desktop nativo para Windows com Tauri 2 — v1.2
