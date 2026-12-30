import { supabase } from '../lib/supabase';
import { MediaItem, Club } from '../types/models';

// === AUTENTICAÇÃO ===
export const authService = {
  async signUp(email: string, password: string, username: string, displayName: string) {
    return supabase.auth.signUp({
      email,
      password,
      options: { data: { username, display_name: displayName } },
    });
  },
  async signIn(email: string, password: string) {
    return supabase.auth.signInWithPassword({ email, password });
  },
  async signOut() {
    return supabase.auth.signOut();
  },
  async resetPassword(email: string) {
    return supabase.auth.resetPasswordForEmail(email);
  },
};

// === ESTANTE DO USUÁRIO ===
export const shelfService = {
  async getMyItems() {
    const { data, error } = await supabase
      .from('media_items')
      .select('*')
      .is('deleted_at', null)
      .order('updated_at', { ascending: false });
    if (error) throw error;
    return data;
  },

  async addItem(item: Partial<MediaItem> & { user_id: string }) {
    const { data, error } = await supabase
      .from('media_items')
      .insert(item)
      .select()
      .single();
    if (error) throw error;
    return data;
  },

  async moveToTrash(itemId: string) {
    const { error } = await supabase
      .from('media_items')
      .update({ deleted_at: new Date().toISOString() })
      .eq('id', itemId);
    if (error) throw error;
  },
};

// === CLUBES E RANKING COM DESEMPATE ===
export const clubService = {
  async getClubRanking(clubId: string) {
    const { data, error } = await supabase
      .from('club_members')
      .select('*, profiles(username, display_name, avatar_url)')
      .eq('club_id', clubId)
      .order('score', { ascending: false })
      .order('score_reached_at', { ascending: true }); // Desempate: quem atingiu primeiro fica na frente
    if (error) throw error;
    return data;
  },
};
