-- 创建 tasks 表
CREATE TABLE IF NOT EXISTS tasks (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    user_id UUID NOT NULL REFERENCES auth.users(id),
    content TEXT NOT NULL,
    date DATE NOT NULL DEFAULT CURRENT_DATE,
    type VARCHAR(10) NOT NULL DEFAULT 'task' CHECK (type IN ('task', 'knowledge')),
    is_top BOOLEAN NOT NULL DEFAULT false,
    is_completed BOOLEAN NOT NULL DEFAULT false
);

-- 创建 tags 表
CREATE TABLE IF NOT EXISTS tags (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    task_id UUID NOT NULL REFERENCES tasks(id) ON DELETE CASCADE,
    type VARCHAR(10) NOT NULL CHECK (type IN ('country', 'product')),
    value VARCHAR(100) NOT NULL
);

-- 创建 task_updates 表（回复）
CREATE TABLE IF NOT EXISTS task_updates (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    task_id UUID NOT NULL REFERENCES tasks(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES auth.users(id),
    content TEXT NOT NULL,
    date DATE NOT NULL DEFAULT CURRENT_DATE
);

-- 创建 user_configs 表
CREATE TABLE IF NOT EXISTS user_configs (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    user_id UUID NOT NULL REFERENCES auth.users(id),
    key VARCHAR(20) NOT NULL CHECK (key IN ('countries', 'products')),
    value JSONB NOT NULL DEFAULT '[]'::jsonb,
    UNIQUE(user_id, key)
);

-- 创建索引
CREATE INDEX IF NOT EXISTS idx_tasks_user_id ON tasks(user_id);
CREATE INDEX IF NOT EXISTS idx_tags_task_id ON tags(task_id);
CREATE INDEX IF NOT EXISTS idx_task_updates_task_id ON task_updates(task_id);
CREATE INDEX IF NOT EXISTS idx_user_configs_user_id ON user_configs(user_id);

-- 启用 Row-Level Security
ALTER TABLE tasks ENABLE ROW LEVEL SECURITY;
ALTER TABLE tags ENABLE ROW LEVEL SECURITY;
ALTER TABLE task_updates ENABLE ROW LEVEL SECURITY;
ALTER TABLE user_configs ENABLE ROW LEVEL SECURITY;

-- tasks RLS 策略（用户可以读写自己的数据）
CREATE POLICY "users_own_tasks_select" ON tasks
    FOR SELECT USING (auth.uid() = user_id);
CREATE POLICY "users_own_tasks_insert" ON tasks
    FOR INSERT WITH CHECK (auth.uid() = user_id);
CREATE POLICY "users_own_tasks_update" ON tasks
    FOR UPDATE USING (auth.uid() = user_id);
CREATE POLICY "users_own_tasks_delete" ON tasks
    FOR DELETE USING (auth.uid() = user_id);

-- tags RLS 策略（通过关联的 task 判断权限）
CREATE POLICY "users_own_tags_select" ON tags
    FOR SELECT USING (
        EXISTS (SELECT 1 FROM tasks WHERE tasks.id = tags.task_id AND tasks.user_id = auth.uid())
    );
CREATE POLICY "users_own_tags_insert" ON tags
    FOR INSERT WITH CHECK (
        EXISTS (SELECT 1 FROM tasks WHERE tasks.id = tags.task_id AND tasks.user_id = auth.uid())
    );
CREATE POLICY "users_own_tags_update" ON tags
    FOR UPDATE USING (
        EXISTS (SELECT 1 FROM tasks WHERE tasks.id = tags.task_id AND tasks.user_id = auth.uid())
    );
CREATE POLICY "users_own_tags_delete" ON tags
    FOR DELETE USING (
        EXISTS (SELECT 1 FROM tasks WHERE tasks.id = tags.task_id AND tasks.user_id = auth.uid())
    );

-- task_updates RLS 策略
CREATE POLICY "users_own_updates_select" ON task_updates
    FOR SELECT USING (
        EXISTS (SELECT 1 FROM tasks WHERE tasks.id = task_updates.task_id AND tasks.user_id = auth.uid())
    );
CREATE POLICY "users_own_updates_insert" ON task_updates
    FOR INSERT WITH CHECK (
        EXISTS (SELECT 1 FROM tasks WHERE tasks.id = task_updates.task_id AND tasks.user_id = auth.uid())
    );
CREATE POLICY "users_own_updates_delete" ON task_updates
    FOR DELETE USING (
        EXISTS (SELECT 1 FROM tasks WHERE tasks.id = task_updates.task_id AND tasks.user_id = auth.uid())
    );

-- user_configs RLS 策略
CREATE POLICY "users_own_configs_select" ON user_configs
    FOR SELECT USING (auth.uid() = user_id);
CREATE POLICY "users_own_configs_insert" ON user_configs
    FOR INSERT WITH CHECK (auth.uid() = user_id);
CREATE POLICY "users_own_configs_update" ON user_configs
    FOR UPDATE USING (auth.uid() = user_id);
CREATE POLICY "users_own_configs_delete" ON user_configs
    FOR DELETE USING (auth.uid() = user_id);