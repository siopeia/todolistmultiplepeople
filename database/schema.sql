-- Multi-User TodoList Database Schema
-- Supabase PostgreSQL with Row-Level Security

-- ============================================================
-- Tables
-- ============================================================

-- Tasks table
CREATE TABLE tasks (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  title TEXT NOT NULL,
  content TEXT,
  date DATE NOT NULL,
  is_top BOOLEAN DEFAULT FALSE,
  is_completed BOOLEAN DEFAULT FALSE,
  is_knowledge_point BOOLEAN DEFAULT FALSE,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Tags table (normalized, per-user tags)
CREATE TABLE tags (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  task_id UUID NOT NULL REFERENCES tasks(id) ON DELETE CASCADE,
  type VARCHAR(20) NOT NULL CHECK (type IN ('country', 'product', 'category1', 'category2')),
  value VARCHAR(100) NOT NULL,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- User configs table (stores each user's custom tag lists)
CREATE TABLE user_configs (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  key VARCHAR(50) NOT NULL CHECK (key IN ('products', 'category1', 'category2')),
  value JSONB NOT NULL, -- e.g., ["iPhone", "Android"] or ["产品", "管理", "质量", "法规"]
  UNIQUE (user_id, key)
);

-- ============================================================
-- Indexes (optional - skip for initial deployment)
-- ============================================================

-- Uncomment for production optimization:
-- CREATE INDEX idx_tasks_user_id ON tasks(user_id);
-- CREATE INDEX idx_tasks_date ON tasks(date DESC);
-- CREATE INDEX idx_tasks_user_completed ON tasks(user_id, is_completed);
-- CREATE INDEX idx_tags_task_id ON tags(task_id);
-- CREATE INDEX idx_tags_type_value ON tags(type, value);
-- CREATE INDEX idx_user_configs_user_id ON user_configs(user_id);

-- ============================================================
-- Row-Level Security (RLS) Policies
-- ============================================================

-- Enable RLS on all tables
ALTER TABLE tasks ENABLE ROW LEVEL SECURITY;
ALTER TABLE tags ENABLE ROW LEVEL SECURITY;
ALTER TABLE user_configs ENABLE ROW LEVEL SECURITY;

-- Tasks: Users can only read/write their own tasks
CREATE POLICY "Users can view own tasks"
  ON tasks FOR SELECT
  USING (auth.uid() = user_id);

CREATE POLICY "Users can insert own tasks"
  ON tasks FOR INSERT
  WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update own tasks"
  ON tasks FOR UPDATE
  USING (auth.uid() = user_id);

CREATE POLICY "Users can delete own tasks"
  ON tasks FOR DELETE
  USING (auth.uid() = user_id);

-- Tags: Users can only read/write their own task tags
CREATE POLICY "Users can view own task tags"
  ON tags FOR SELECT
  USING (
    EXISTS (
      SELECT 1 FROM tasks
      WHERE tasks.id = tags.task_id AND tasks.user_id = auth.uid()
    )
  );

CREATE POLICY "Users can insert own task tags"
  ON tags FOR INSERT
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM tasks
      WHERE tasks.id = tags.task_id AND tasks.user_id = auth.uid()
    )
  );

CREATE POLICY "Users can delete own task tags"
  ON tags FOR DELETE
  USING (
    EXISTS (
      SELECT 1 FROM tasks
      WHERE tasks.id = tags.task_id AND tasks.user_id = auth.uid()
    )
  );

-- UserConfigs: Users can only read/write their own config
CREATE POLICY "Users can view own config"
  ON user_configs FOR SELECT
  USING (auth.uid() = user_id);

CREATE POLICY "Users can insert own config"
  ON user_configs FOR INSERT
  WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can update own config"
  ON user_configs FOR UPDATE
  USING (auth.uid() = user_id);

CREATE POLICY "Users can delete own config"
  ON user_configs FOR DELETE
  USING (auth.uid() = user_id);

-- ============================================================
-- Helper Functions
-- ============================================================

-- Function to update updated_at timestamp
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$ language 'plpgsql';

-- Triggers for auto-updating updated_at
CREATE TRIGGER update_tasks_updated_at BEFORE UPDATE ON tasks
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();