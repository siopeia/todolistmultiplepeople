---
name: multi-user-todolist-supabase-tasks-6h
description: Task breakdown for 200-user todolist using Supabase + Vercel (6-hour sprint)
metadata:
  type: tasks
---

# Multi-User TodoList Implementation Tasks (6-Hour Sprint)
## Technology: Supabase + Vercel (Free Tier)

## 时间分配策略

### 必须完成 (5小时)
- Supabase 基础配置: 30分钟
- 数据库表 + RLS: 45分钟
- 前端认证集成: 1.5小时
- 核心功能迁移: 1.5小时
- 基本测试 + 部署: 1小时

### 暂时跳过 (可后期优化)
- 数据库索引 (使用默认性能)
- 完整跨浏览器测试 (只测试 Chrome)
- 性能测试 (默认够用)
- 自定义域名
- 完整文档 (只写 README)

---

## Phase 1: Supabase 基础配置 (30分钟)

### Task 1.1: 创建 Supabase 项目
**Description:** 快速创建项目并获取凭证。

**Acceptance Criteria:**
- [ ] 创建项目
- [ ] 记录 URL 和 anon key

**Verification:**
- [ ] 项目可以访问

**Dependencies:** None

**Estimated:** 10分钟

---

### Task 1.2: 创建数据库表
**Description:** 创建核心表结构。

**Acceptance Criteria:**
- [ ] tasks 表创建
- [ ] tags 表创建
- [ ] user_configs 表创建

**Verification:**
- [ ] 表出现在 Database → Tables

**Dependencies:** Task 1.1

**Estimated:** 15分钟

---

### Task 1.3: 配置 RLS
**Description:** 配置基本的数据隔离策略。

**Acceptance Criteria:**
- [ ] 启用 RLS
- [ ] 创建基本 policy（users can view/update own data）

**Verification:**
- [ ] 创建两个测试用户，验证隔离

**Dependencies:** Task 1.2

**Estimated:** 5分钟

---

## Phase 2: 前端认证集成 (1.5小时)

### Task 2.1: 引入 Supabase SDK
**Description:** 添加 SDK 并初始化。

**Acceptance Criteria:**
- [ ] 添加 CDN 链接
- [ ] 初始化客户端
- [ ] 配置环境变量

**Estimated:** 10分钟

---

### Task 2.2: 实现认证 UI
**Description:** 登录/注册界面。

**Acceptance Criteria:**
- [ ] 登录表单
- [ ] 注册表单
- [ ] 登录状态检查
- [ ] 登录/登出逻辑

**Estimated:** 1小时

---

### Task 2.3: 测试认证流程
**Description:** 确保认证正常工作。

**Acceptance Criteria:**
- [ ] 可以注册
- [ ] 可以登录
- [ ] 可以登出

**Estimated:** 20分钟

---

## Phase 3: 核心功能迁移 (1.5小时)

### Task 3.1: 迁移任务创建
**Description:** 使用 Supabase 创建任务。

**Acceptance Criteria:**
- [ ] 调用 supabase.from('tasks').insert()
- [ ] 包含 user_id
- [ ] 保存标签到 tags 表

**Estimated:** 20分钟

---

### Task 3.2: 迁移任务列表
**Description:** 从 Supabase 加载任务。

**Acceptance Criteria:**
- [ ] 调用 supabase.from('tasks').select('*, tags(*)')
- [ ] 显示任务和标签
- [ ] 只显示当前用户数据

**Estimated:** 20分钟

---

### Task 3.3: 迁移任务操作
**Description:** 删除、编辑、完成、置顶。

**Acceptance Criteria:**
- [ ] delete(), update() 正常工作
- [ ] RLS 确保只能操作自己的任务

**Estimated:** 20分钟

---

### Task 3.4: 迁移标签和配置
**Description:** 标签管理和用户配置。

**Acceptance Criteria:**
- [ ] 标签检测使用用户配置
- [ ] 保存/加载用户配置
- [ ] 添加/删除自定义标签

**Estimated:** 20分钟

---

### Task 3.5: 迁移搜索和筛选
**Description:** 搜索和标签筛选。

**Acceptance Criteria:**
- [ ] 搜索功能
- [ ] 标签筛选
- [ ] 防抖

**Estimated:** 10分钟

---

## Phase 4: 测试与部署 (1小时)

### Task 4.1: 基本功能测试
**Description:** 测试核心流程。

**Acceptance Criteria:**
- [ ] 完整用户流程（注册 → 添加任务 → 编辑 → 删除）
- [ ] 多用户隔离验证
- [ ] 用户配置独立验证

**Estimated:** 30分钟

---

### Task 4.2: 部署到 Vercel
**Description:** 快速部署。

**Acceptance Criteria:**
- [ ] 连接 Git 到 Vercel
- [ ] 配置环境变量
- [ ] 部署成功
- [ ] 测试生产环境

**Estimated:** 30分钟

---

## 时间线

| 时间 | 任务 |
|------|------|
| 0:00-0:30 | Phase 1: Supabase 配置 |
| 0:30-2:00 | Phase 2: 认证集成 |
| 2:00-3:30 | Phase 3: 核心功能迁移 |
| 3:30-4:00 | Break |
| 4:00-4:30 | Phase 4.1: 测试 |
| 4:30-5:00 | Phase 4.2: 部署 |
| 5:00-6:00 | 缓冲时间/修复 |

## 文件清单

### 需要创建
- `database/schema.sql` (数据库表和 RLS)
- `.env.example` (环境变量模板)
- `README.md` (更新使用说明)

### 需要修改
- `index.html` (大幅修改，集成 Supabase)

## 验收标准 (精简版)

### 必须满足
- [ ] 200用户可以独立注册和使用
- [ ] 用户数据严格隔离
- [ ] 每个用户拥有自己的标签配置
- [ ] 所有核心功能正常（添加、编辑、删除、完成、置顶）
- [ ] 标签检测基于用户配置
- [ ] 部署在 Vercel（HTTPS）

### 暂缓（可后期优化）
- ⏸️ 数据库索引（后期添加）
- ⏸️ 跨浏览器测试（只测试 Chrome）
- ⏸️ 性能优化
- ⏸️ 自定义域名
- ⏸️ 详细文档

## 风险与应对

| 风险 | 应对 |
|------|------|
| 时间不够 | 跳过非关键测试，快速上线 |
| RLS 配置错误 | 简化测试，只验证基本隔离 |
| 部署问题 | 使用 Vercel CLI 快速部署 |

## 成功指标

- [ ] 6小时内完成部署
- [ ] 至少 2 个用户可以独立使用
- [ ] 数据隔离验证通过
- [ ] 核心功能无重大 bug