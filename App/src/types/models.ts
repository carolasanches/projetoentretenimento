export type MediaCategory = 'livros' | 'series' | 'filmes' | 'animes' | 'mangas' | 'jogos';
export type ItemStatus = 'quero_conhecer' | 'em_andamento' | 'pausado' | 'concluido' | 'abandonado';
export type VisibilityLevel = 'publico' | 'amigos' | 'privado';

export interface MediaItem {
  id: string;
  title: string;
  originalTitle?: string;
  category: MediaCategory;
  status: ItemStatus;
  rating?: number; // 0 a 5 (incrementos de 0.5)
  coverUrl?: string;
  year?: number;
  creator?: string; // autor, diretor, estúdio
  synopsis?: string;
  notes?: string;
  isFavorite: boolean;
  progress?: {
    current: number;
    total?: number;
    unit: 'capitulos' | 'paginas' | 'episodios' | 'temporadas' | 'horas' | 'porcentagem';
  };
  startedAt?: string;
  finishedAt?: string;
  createdAt: string;
  updatedAt: string;
  deletedAt?: string | null; // Lixeira / LGPD
}

export interface CustomList {
  id: string;
  name: string;
  description?: string;
  visibility: VisibilityLevel;
  itemIds: string[];
  likesCount: number;
  createdAt: string;
  updatedAt: string;
  deletedAt?: string | null;
}

export interface ClubSuggestion {
  id: string;
  itemId: string;
  title: string;
  category: MediaCategory;
  suggestedByUserId: string;
  suggestedAt: string;
}

export interface ClubMember {
  userId: string;
  username: string;
  nickname?: string;
  role: 'dono' | 'membro';
  joinedAt: string;
  score: number;
  scoreReachedAt: string; // Critério de desempate (timestamp mais antigo)
}

export interface Club {
  id: string;
  name: string;
  description?: string;
  category: MediaCategory | 'misto';
  visibility: 'publico' | 'privado';
  currentItemId?: string;
  members: ClubMember[];
  suggestions: ClubSuggestion[];
  createdAt: string;
  deletedAt?: string | null;
}

export interface Comment {
  id: string;
  targetType: 'item' | 'lista' | 'clube' | 'feed';
  targetId: string;
  authorId: string;
  authorName: string;
  content: string;
  hasSpoiler: boolean; // Modo Spoiler v0.20
  spoilerTitle?: string;
  likes: number;
  createdAt: string;
  deletedAt?: string | null;
}
