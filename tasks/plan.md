---
name: multi-user-todolist-supabase-vercel
description: 200-user todolist migration using Supabase + Vercel (free tier)
metadata:
  type: plan
---

# Multi-User TodoList Migration Plan
## Technology: Supabase + Vercel (Free Tier)

## Architecture Overview

### Final Architecture
```
┌─────────────────────────────────────────────────────────────┐
│                      Browser                                │
│              index.html (单文件或简单拆分)                    │
│        Supabase JavaScript Client (v2)                      │
└────────────────────┬────────────────────────────────────────┘
                     │ HTTPS
                     ▼
┌─────────────────────────────────────────────────────────────┐
│                    Supabase (托管服务)                       │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐     │
│  │ PostgreSQL   │  │   Auth       │  │   Storage    │     │
│  │ (数据库)     │  │ (认证)       │  │ (可选)       │     │
│  │ Row-Level    │  │ JWT Tokens   │  │              │     │
│  │ Security     │  │              │  │              │     │
│  └──────────────┘  └──────────────┘  └──────────────┘     │
└─────────────────────────────────────────────────────────────┘
                           │
                           ▼
┌─────────────────────────────────────────────────────────────┐
│                      Vercel (托管)                           │
│                 静态文件托管 + HTTPS                         │
└─────────────────────────────────────────────────────────────┘
```

### Why This Stack?

| Component | Choice | Reason |
|-----------|--------|--------|
| **Backend** | Supabase | 免费额度支持500MB数据库 + 5万月活用户，200人完全够用 |
| **Database** | PostgreSQL (Supabase内置) | 强大的SQL，支持索引和复杂查询 |
| **Auth** | Supabase Auth | 内置邮箱密码认证，JWT自动管理，无需自己实现 |
| **Security** | Row-Level Security | SQL级别的用户数据隔离，自动强制 |
| **Hosting** | Vercel | 免费托管，自动HTTPS，全球CDN，零配置部署 |
| **Frontend** | 保持单文件HTML | 维持简单性，直接集成Supabase SDK |

### Cost Analysis (Free Tier)

**Supabase 免费额度：**
- 数据库存储：500MB
- 文件存储：2GB
- 月活用户：50,000 MAU（200人仅需1.6%）
- 带宽：500MB/月
- 出站流量：1GB/月

**估算200用户使用量：**
- 任务数据：假设每用户100个任务 × 1KB = 200KB
- 配置数据：假设每用户5KB = 1MB
- 总计：~1MB（占免费额度0.2%）
- **结论：免费额度完全够用**

**Vercel 免费额度：**
- 100GB 带宽/月
- 无限部署
- 自动HTTPS
- 全球CDN

**总成本：$0/月**

## Database Schema Design

### Tables

```sql
-- 任务表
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

-- 标签表（规范化，每个用户独立的标签）
CREATE TABLE tags (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  task_id UUID NOT NULL REFERENCES tasks(id) ON DELETE CASCADE,
  type VARCHAR(20) NOT NULL CHECK (type IN ('country', 'product', 'category1', 'category2')),
  value VARCHAR(100) NOT NULL,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 用户配置表（存储每个用户的自定义标签列表）
CREATE TABLE user_configs (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  key VARCHAR(50) NOT NULL CHECK (key IN ('products', 'category1', 'category2')),
  value JSONB NOT NULL, -- 例如: ["iPhone", "Android"] 或 ["产品", "管理", "质量", "法规"]
  UNIQUE (user_id, key)
);

-- 索引（优化查询性能）
CREATE INDEX idx_tasks_user_id ON tasks(user_id);
CREATE INDEX idx_tasks_date ON tasks(date DESC);
CREATE INDEX idx_tasks_user_completed ON tasks(user_id, is_completed);
CREATE INDEX idx_tags_task_id ON tags(task_id);
CREATE INDEX idx_tags_type_value ON tags(type, value);
CREATE INDEX idx_user_configs_user_id ON user_configs(user_id);

-- 用户隔离：删除用户时自动删除其所有数据
```

### Row-Level Security (RLS) Policies

```sql
-- 启用 RLS
ALTER TABLE tasks ENABLE ROW LEVEL SECURITY;
ALTER TABLE tags ENABLE ROW LEVEL SECURITY;
ALTER TABLE user_configs ENABLE ROW LEVEL SECURITY;

-- Tasks：用户只能读写自己的任务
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

-- Tags：用户只能读写自己任务的标签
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

-- UserConfigs：用户只能读写自己的配置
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
```

### RLS 工作原理

当用户发送请求时，Supabase 自动：
1. 验证 JWT token，提取 `auth.uid()`
2. 在执行 SQL 时自动添加 `WHERE user_id = auth.uid()` 条件
3. 即使忘记在代码中添加过滤，数据库也会拒绝访问其他用户数据
4. **零数据泄漏风险**

## API 设计（使用 Supabase Client）

### 无需自定义后端 API

直接使用 Supabase JavaScript Client，通过 PostgreSQL 客户端查询：

```javascript
// 认证
supabase.auth.signUp({ email, password })
supabase.auth.signInWithPassword({ email, password })
supabase.auth.signOut()

// 任务 CRUD
supabase.from('tasks').select('*').eq('user_id', user.id)
supabase.from('tasks').insert({ title, content, user_id })
supabase.from('tasks').update({ is_completed: true }).eq('id', taskId)
supabase.from('tasks').delete().eq('id', taskId)

// 标签（带关系）
supabase.from('tasks').select('*, tags(*)').eq('id', taskId)
supabase.from('tags').insert({ task_id, type, value })

// 搜索和筛选
supabase.from('tasks').select('*')
  .or(`content.ilike.%${query}%,title.ilike.%${query}%`)
  .in('tags.value', filterValues)

// 配置
supabase.from('user_configs').select('*').eq('user_id', user.id)
```

## Implementation Strategy

### Phase 1: Supabase Setup (1-2 hours)
1. 创建 Supabase 项目
2. 启用 Email/Password 认证
3. 创建数据库表和索引
4. 配置 Row-Level Security
5. 获取项目 URL 和 anon key
6. 测试数据库连接

### Phase 2: Frontend Integration (8-12 hours)
1. 引入 Supabase SDK (`<script src="https://cdn.jsdelivr.net/npm/@supabase/supabase-js@2"></script>`)
2. 实现登录/注册 UI
3. 替换 LocalStorage 为 Supabase 调用
4. 实现任务 CRUD
5. 实现标签管理
6. 实现配置管理
7. 实现搜索和筛选
8. 实现导出（生成 CSV 在前端，无需后端）

### Phase 3: Testing (2-4 hours)
1. 测试注册和登录
2. 测试多用户数据隔离
3. 测试所有功能
4. 跨浏览器测试

### Phase 4: Deployment (1-2 hours)
1. 将 index.html 部署到 Vercel
2. 配置 Supabase 环境变量
3. 测试生产环境
4. 设置域名（可选）

### Total Time: 12-20 hours (1-3个工作日)

## Data Migration

由于当前使用 LocalStorage，没有需要迁移的数据。

### 如果用户有现有数据需要导入：
1. 用户可以导出为 CSV（当前功能）
2. 在多用户版本中添加 CSV 导入功能（可选）

## Security Considerations

### Supabase 自动处理：
- ✅ HTTPS 加密传输
- ✅ JWT 认证（自动 token 刷新）
- ✅ Row-Level Security（数据库级别的用户隔离）
- ✅ SQL 注入防护（参数化查询）
- ✅ CORS 配置（在 Supabase Dashboard）
- ✅ 速率限制（免费额度：100 req/sec）

### 前端需要处理：
- ✅ XSS 防护（用户输入消毒）
- ✅ XSS 防护（Supabase 默认开启）
- ✅ 存储敏感 token（localStorage 或 httpOnly cookie）

## Deployment Architecture

### Vercel 部署方式

#### 方式 1: 单文件部署（推荐，最简单）
```bash
# 项目结构
todolist/
├── index.html
├── vercel.json (可选，配置重定向等)
└── README.md

# 部署命令
vercel deploy
```

#### 方式 2: Git 部署
```bash
# 推送到 GitHub/GitLab
git push origin main

# Vercel 自动部署
```

### 环境变量配置
在 Vercel Dashboard 或 `.env` 文件中设置：
```env
NEXT_PUBLIC_SUPABASE_URL=https://xxx.supabase.co
NEXT_PUBLIC_SUPABASE_ANON_KEY=eyJhbGc...（anon key）
```

### 无需 Serverless Functions
因为所有逻辑在前端，Supabase 直接提供数据库访问。

## Monitoring & Maintenance

### Supabase Dashboard 提供：
- 数据库查询日志
- 认证日志
- 存储使用情况
- 带宽使用情况
- 错误追踪

### Vercel Dashboard 提供：
- 访问日志
- 错误日志
- 性能指标
- 构建日志

### 无需额外配置：
- 自动备份（Supabase 每日自动备份）
- 自动扩展
- 自动 SSL 证书

## User Onboarding Flow

### 新用户流程：
1. 打开网站
2. 点击"注册"
3. 输入邮箱和密码
4. 收到确认邮件（可选，可关闭）
5. 登录
6. 看到空的任务列表
7. 开始使用

### 现有用户数据迁移：
- 由于使用 LocalStorage，数据仅在本地
- 用户可以手动复制粘贴，或提供 CSV 导入功能

## Risk Assessment

| Risk | Impact | Probability | Mitigation |
|------|--------|-------------|------------|
| Supabase 免费额度超出 | Medium | Low | 200用户远低于5万MAU限制 |
| 数据库连接失败 | High | Low | Supabase 99.9% SLA，前端显示错误 |
| RLS 配置错误导致数据泄漏 | Critical | Low | 测试时创建多个账号验证隔离 |
| 用户忘记密码 | Low | High | Supabase 内置密码重置功能 |
| XSS 攻击 | Medium | Low | 使用textContent而非innerHTML |
| CSRF 攻击 | Medium | Low | Supabase 自动防护 |

## Development Workflow

### 本地开发
```bash
# 1. 克隆项目
git clone <repo>
cd todolist

# 2. 直接用浏览器打开 index.html
# 或使用 Live Server
npx serve .

# 3. 配置 Supabase 连接
# 在 index.html 中设置 URL 和 key
```

### 生产部署
```bash
# 1. 推送到 GitHub
git push origin main

# 2. Vercel 自动部署
# 或手动部署
vercel deploy --prod
```

## Key Implementation Details

### 1. 认证流程
```javascript
const supabase = createClient(SUPABASE_URL, SUPABASE_ANON_KEY);

// 注册
const { data, error } = await supabase.auth.signUp({
  email: 'user@example.com',
  password: 'password123'
});

// 登录
const { data, error } = await supabase.auth.signInWithPassword({
  email: 'user@example.com',
  password: 'password123'
});

// 获取当前用户
const { data: { user } } = await supabase.auth.getUser();

// 登出
await supabase.auth.signOut();
```

### 2. 用户数据隔离（自动）
```javascript
// RLS 自动添加 WHERE user_id = auth.uid()
// 即使代码中没有 .eq('user_id', user.id)，也不会泄漏数据
const { data, error } = await supabase
  .from('tasks')
  .select('*');  // 只返回当前用户的任务
```

### 3. 标签检测（在前端或数据库触发器）
```javascript
// 标签检测从前端读取用户配置
async function extractTags(text, userConfig) {
  const tags = [];
  const config = {
    products: userConfig.products || [],
    category1: userConfig.category1 || [],
    category2: userConfig.category2 || []
  };

  // 检测产品
  config.products.forEach(product => {
    if (text.includes(product)) {
      tags.push({ type: 'product', value: product });
    }
  });

  // 检测类别1
  config.category1.forEach(cat => {
    if (text.includes(cat)) {
      tags.push({ type: 'category1', value: cat });
    }
  });

  // 检测类别2
  config.category2.forEach(cat => {
    if (text.includes(cat)) {
      tags.push({ type: 'category2', value: cat });
    }
  });

  return tags;
}
```

### 4. 搜索和筛选
```javascript
// 全文搜索
const { data } = await supabase
  .from('tasks')
  .select('*, tags(*)')
  .or(`content.ilike.%${query}%,title.ilike.%${query}%`);

// 按标签筛选
const { data } = await supabase
  .from('tasks')
  .select('*, tags(*)')
  .filter('tags.type', 'eq', 'country')
  .filter('tags.value', 'eq', '中国');
```

## Migration Checklist

### Pre-Migration
- [x] 明确需求（200用户，免费预算，Supabase + Vercel）
- [ ] 注册 Supabase 账号
- [ ] 注册 Vercel 账号
- [ ] 获取 Supabase URL 和 anon key

### Setup
- [ ] 创建 Supabase 项目
- [ ] 创建数据库表
- [ ] 创建索引
- [ ] 配置 RLS
- [ ] 启用 Email 认证
- [ ] 测试数据库连接

### Development
- [ ] 引入 Supabase SDK
- [ ] 实现认证 UI
- [ ] 迁移任务 CRUD
- [ ] 迁移标签管理
- [ ] 迁移配置管理
- [ ] 迁移搜索和筛选
- [ ] 移除导出（不需要）或保留在前端

### Testing
- [ ] 测试注册流程
- [ ] 测试登录流程
- [ ] 测试多用户数据隔离
- [ ] 测试所有功能
- [ ] 测试错误处理

### Deployment
- [ ] 部署到 Vercel
- [ ] 配置环境变量
- [ ] 测试生产环境
- [ ] 设置自定义域名（可选）

### Post-Deployment
- [ ] 监控 Supabase 使用情况
- [ ] 监控 Vercel 访问日志
- [ ] 收集用户反馈

## Success Criteria

- [ ] 200用户可以同时使用
- [ ] 用户数据严格隔离（无法访问其他用户数据）
- [ ] 所有功能正常工作
- [ ] 响应时间 < 1秒
- [ ] 无需技术维护（自动备份、自动扩展）
- [ ] 成本为 $0/月
- [ ] 部署在 Vercel
- [ ] HTTPS 加密传输