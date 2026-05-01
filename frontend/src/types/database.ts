export type Video = {
  id: string;
  owner_id: string;
  title: string;
  youtube_video_id: string;
  thumbnail_url: string | null;
  og_description: string | null;
  is_public: boolean;
  genre: string | null;
  difficulty: number | null;
  tags: string[];
  created_at: string;
  updated_at: string;
};

export type VideoMark = {
  id: string;
  video_id: string;
  user_id: string;
  t_seconds: number;
  label: string;
  sort_order: number;
  created_at: string;
};

export type VideoNote = {
  id: string;
  video_id: string;
  user_id: string;
  body: string;
  t_seconds: number | null;
  created_at: string;
  updated_at: string;
};
