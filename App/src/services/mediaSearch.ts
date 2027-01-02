import { supabase } from '../lib/supabase';
import type { MediaCategory } from '../types/models';

export interface SearchResultItem {
  externalId: string;
  title: string;
  originalTitle?: string;
  category: MediaCategory;
  year?: number;
  creator?: string;
  coverUrl?: string;
  synopsis?: string;
}

export async function searchMediaCatalog(
  query: string,
  category: MediaCategory
): Promise<SearchResultItem[]> {
  if (!query.trim()) return [];

  // 1. FILMES E SÉRIES (Via Supabase Edge Function Segura)
  if (category === 'filmes' || category === 'series') {
    const { data, error } = await supabase.functions.invoke('search-tmdb', {
      body: { query, type: category === 'series' ? 'tv' : 'movie' },
    });

    if (error) throw error;
    return (data?.results || []).map((item: any) => ({
      ...item,
      category,
      year: item.year ? Number(item.year) : undefined,
    }));
  }

  // 2. LIVROS (Open Library API — Gratuita e sem chave)
  if (category === 'livros') {
    const res = await fetch(
      `https://openlibrary.org{encodeURIComponent(query)}&limit=10`
    );
    const data = await res.json();

    return (data.docs || []).map((doc: any) => ({
      externalId: doc.key,
      title: doc.title,
      category: 'livros',
      year: doc.first_publish_year,
      creator: doc.author_name?.[0] || 'Autor desconhecido',
      coverUrl: doc.cover_i
        ? `https://openlibrary.org{doc.cover_i}-M.jpg`
        : undefined,
      synopsis: '',
    }));
  }

  // 3. ANIMES E MANGÁS (AniList GraphQL API — Gratuita e sem chave)
  if (category === 'animes' || category === 'mangas') {
    const graphqlQuery = `
      query ($search: String, $type: MediaType) {
        Page(page: 1, perPage: 10) {
          media(search: $search, type: $type) {
            id
            title { romaji english native }
            startDate { year }
            coverImage { large }
            description(asHtml: false)
          }
        }
      }
    `;

    const res = await fetch('https://anilist.co', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        query: graphqlQuery,
        variables: {
          search: query,
          type: category === 'animes' ? 'ANIME' : 'MANGA',
        },
      }),
    });

    const json = await res.json();
    const list = json?.data?.Page?.media || [];

    return list.map((m: any) => ({
      externalId: String(m.id),
      title: m.title.english || m.title.romaji,
      originalTitle: m.title.native,
      category,
      year: m.startDate?.year,
      coverUrl: m.coverImage?.large,
      synopsis: m.description?.replace(/<[^>]*>?/gm, '') || '',
    }));
  }

  // 4. JOGOS (Entrada manual rápida na v1.0)
  return [];
}
