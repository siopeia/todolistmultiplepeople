# 任务与知识点一体化管理工具 - 技术架构

## 1. 架构设计

```mermaid
flowchart TD
    A["浏览器（index.html）"] --> B["Supabase JS SDK (CDN)"]
    B --> C["Supabase Auth"]
    B --> D["Supabase PostgreSQL"]
    D --> E["tasks 表"]
    D --> F["tags 表"]
    D --> G["task_updates 表"]
    D --> H["user_configs 表"]
    
    I["Vercel 托管"] --> A
```

## 2. 技术选型

| 层级 | 技术 | 说明 |
|------|------|------|
| 前端 | 原生 HTML + CSS + JavaScript | 单文件架构，所有代码在 `index.html` 中 |
| 样式 | 原生 CSS（CSS 变量 + Flexbox + Grid） | 无框架依赖 |
| 后端 | Supabase (PostgreSQL + Auth) | BaaS 方案，$0/月免费额度 |
| 托管 | Vercel | 静态托管 + HTTPS，$0/月 |
| SDK | Supabase JS SDK (CDN) | 通过 `<script>` 标签引入 |

## 3. 路由定义

| 视图/状态 | 说明 |
|-----------|------|
| 登录/注册页 | 未认证用户，邮箱密码登录或注册 |
| 任务页面 | 认证后默认页面，显示 type='task' 的条目 |
| 知识点页面 | Tab 切换，显示 type='knowledge' 的条目 |
| 设置模态框 | 在任何页面可打开，管理国家/产品列表 |

## 4. API 定义

### Supabase Auth API

| 方法 | 功能 | 说明 |
|------|------|------|
| `signUp()` | 注册 | 邮箱+密码 |
| `signInWithPassword()` | 登录 | 邮箱+密码 |
| `signOut()` | 登出 | 清除 session |

### Supabase Database API (RLS 保护)

#### tasks 表操作

| 方法 | 端点 | 说明 |
|------|------|------|
| `from('tasks').insert()` | POST /tasks | 创建任务/知识点 |
| `from('tasks').select().eq('user_id', uid)` | GET /tasks | 获取用户所有条目 |
| `from('tasks').update()` | PATCH /tasks/:id | 更新内容/类型/状态 |
| `from('tasks').delete()` | DELETE /tasks/:id | 删除条目 |

#### tags 表操作

| 方法 | 端点 | 说明 |
|------|------|------|
| `from('tags').insert()` | POST /tags | 添加标签 |
| `from('tags').select().eq('task_id', id)` | GET /tags | 获取任务标签 |
| `from('tags').delete()` | DELETE /tags/:id | 删除标签 |

#### task_updates 表操作

| 方法 | 端点 | 说明 |
|------|------|------|
| `from('task_updates').insert()` | POST /task_updates | 添加回复 |
| `from('task_updates').select().eq('task_id', id)` | GET /task_updates | 获取回复列表 |
| `from('task_updates').delete()` | DELETE /task_updates/:id | 删除回复 |

#### user_configs 表操作

| 方法 | 端点 | 说明 |
|------|------|------|
| `from('user_configs').upsert()` | POST/PATCH /user_configs | 保存用户配置 |
| `from('user_configs').select().eq('user_id', uid)` | GET /user_configs | 获取用户配置 |

## 5. 数据模型

### 5.1 ER 图

```mermaid
erDiagram
    tasks ||--o{ tags : "has"
    tasks ||--o{ task_updates : "has"
    user_configs {
        uuid id PK
        uuid user_id FK
        varchar key
        jsonb value
    }
```

### 5.2 数据定义语言

```sql
-- tasks 表
CREATE TABLE tasks (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    user_id UUID NOT NULL REFERENCES auth.users(id),
    content TEXT NOT NULL,
    date DATE NOT NULL DEFAULT CURRENT_DATE,
    type VARCHAR(10) NOT NULL DEFAULT 'task' CHECK (type IN ('task', 'knowledge')),
    is_top BOOLEAN NOT NULL DEFAULT false,
    is_completed BOOLEAN NOT NULL DEFAULT false,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- tags 表
CREATE TABLE tags (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    task_id UUID NOT NULL REFERENCES tasks(id) ON DELETE CASCADE,
    type VARCHAR(10) NOT NULL CHECK (type IN ('country', 'product')),
    value VARCHAR(100) NOT NULL,
    created_at DATE DEFAULT CURRENT_DATE
);

-- task_updates 表（回复）
CREATE TABLE task_updates (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    task_id UUID NOT NULL REFERENCES tasks(id) ON DELETE CASCADE,
    user_id UUID NOT NULL REFERENCES auth.users(id),
    content TEXT NOT NULL,
    date DATE NOT NULL DEFAULT CURRENT_DATE,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- user_configs 表
CREATE TABLE user_configs (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    user_id UUID NOT NULL REFERENCES auth.users(id),
    key VARCHAR(20) NOT NULL CHECK (key IN ('countries', 'products')),
    value JSONB NOT NULL DEFAULT '[]'::jsonb,
    UNIQUE(user_id, key)
);

-- 索引
CREATE INDEX idx_tasks_user_id ON tasks(user_id);
CREATE INDEX idx_tags_task_id ON tags(task_id);
CREATE INDEX idx_task_updates_task_id ON task_updates(task_id);
CREATE INDEX idx_user_configs_user_id ON user_configs(user_id);

-- Row-Level Security
ALTER TABLE tasks ENABLE ROW LEVEL SECURITY;
ALTER TABLE tags ENABLE ROW LEVEL SECURITY;
ALTER TABLE task_updates ENABLE ROW LEVEL SECURITY;
ALTER TABLE user_configs ENABLE ROW LEVEL SECURITY;

-- tasks RLS 策略
CREATE POLICY "users_own_tasks" ON tasks
    FOR ALL USING (auth.uid() = user_id);

-- tags RLS 策略
CREATE POLICY "users_own_tags" ON tags
    FOR ALL USING (
        EXISTS (
            SELECT 1 FROM tasks
            WHERE tasks.id = tags.task_id AND tasks.user_id = auth.uid()
        )
    );

-- task_updates RLS 策略
CREATE POLICY "users_own_updates" ON task_updates
    FOR ALL USING (
        EXISTS (
            SELECT 1 FROM tasks
            WHERE tasks.id = task_updates.task_id AND tasks.user_id = auth.uid()
        )
    );

-- user_configs RLS 策略
CREATE POLICY "users_own_configs" ON user_configs
    FOR ALL USING (auth.uid() = user_id);
```