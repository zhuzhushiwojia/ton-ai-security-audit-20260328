# 🛡️ AI安全审计工具 - TON Society #1213

## 📋 项目概述
这是一个完整的AI安全审计解决方案，专门为TON生态系统设计。系统结合了传统安全扫描工具和现代AI技术，提供智能合约安全分析、漏洞检测、风险评估和自动化报告生成。

## 🎯 核心功能

### 1. AI安全引擎
- 多模型AI分析（OpenAI、Anthropic、Gemini）
- 智能漏洞识别和分类
- 风险评估和优先级排序
- 自动化修复建议生成

### 2. 智能合约分析器
- Solidity智能合约静态分析
- 常见漏洞模式检测（重入、溢出等）
- 与Slither和Mythril集成
- 代码质量评估

### 3. 漏洞数据库
- CVE/NVD漏洞数据库集成
- 区块链特定漏洞库
- 实时漏洞情报更新
- 向量化语义搜索

### 4. 报告系统
- 自动化审计报告生成
- 多格式输出（PDF、HTML、Markdown）
- 可视化风险仪表板
- 合规性检查报告

## 🚀 快速开始

### 环境要求
- Docker 20.10+
- Docker Compose 2.0+
- 至少 4GB RAM
- 20GB 可用磁盘空间

### 一键部署
```bash
# 克隆项目
git clone https://github.com/your-repo/ton-ai-security-audit.git
cd ton-ai-security-audit

# 复制环境变量模板
cp .env.example .env

# 编辑环境变量（配置API密钥等）
nano .env

# 启动服务
docker-compose up -d

# 查看服务状态
docker-compose ps
```

### 环境变量配置 (.env)
```bash
# AI API密钥
OPENAI_API_KEY=sk-xxx
ANTHROPIC_API_KEY=sk-ant-xxx
GEMINI_API_KEY=AIzaSy-xxx

# 数据库配置
POSTGRES_USER=vulnadmin
POSTGRES_PASSWORD=secure_password_here
POSTGRES_DB=vuln_db

# 监控配置
GRAFANA_PASSWORD=admin123

# 网络配置
NETWORK_SUBNET=172.20.0.0/16
```

## 📊 服务架构

### 服务端口映射
| 服务 | 端口 | 功能 | 访问地址 |
|------|------|------|----------|
| AI安全引擎 | 8000 | 核心AI分析API | http://localhost:8000 |
| 智能合约分析器 | 3000 | 合约安全扫描 | http://localhost:3000 |
| 漏洞数据库 | 5432 | PostgreSQL数据库 | localhost:5432 |
| 向量数据库 | 6333 | Qdrant向量搜索 | http://localhost:6333 |
| Web仪表板 | 8080 | 管理界面 | http://localhost:8080 |
| Prometheus | 9090 | 监控指标 | http://localhost:9090 |
| Grafana | 3001 | 可视化仪表板 | http://localhost:3001 |

### 数据流
1. **输入阶段**: 智能合约代码、配置文件、依赖清单
2. **分析阶段**: 
   - 静态代码分析
   - AI语义分析
   - 漏洞模式匹配
3. **评估阶段**:
   - 风险评估
   - 优先级排序
   - 修复建议生成
4. **输出阶段**:
   - 详细审计报告
   - 可视化仪表板
   - 合规性证明

## 🔧 使用指南

### 1. 扫描智能合约
```bash
# 通过API提交合约扫描
curl -X POST http://localhost:3000/api/scan \
  -H "Content-Type: application/json" \
  -d '{
    "contract_path": "/path/to/contract.sol",
    "scan_type": "full",
    "include_ai_analysis": true
  }'
```

### 2. 生成审计报告
```bash
# 生成PDF报告
curl -X POST http://localhost:8000/api/report/generate \
  -H "Content-Type: application/json" \
  -d '{
    "scan_id": "scan_123",
    "format": "pdf",
    "include_recommendations": true
  }'
```

### 3. 查看监控仪表板
- 访问 http://localhost:3001 (Grafana)
- 用户名: admin
- 密码: admin123 (从.env配置)

## 🛠️ 技术栈

### 后端服务
- **AI安全引擎**: Python 3.11 + FastAPI
- **智能合约分析器**: Node.js 20 + Express
- **漏洞数据库**: PostgreSQL 16
- **向量数据库**: Qdrant 1.9.3

### 前端界面
- **Web仪表板**: React + TypeScript
- **监控界面**: Grafana 10.4.2

### 基础设施
- **容器编排**: Docker Compose 3.8
- **监控**: Prometheus + Grafana
- **网络**: 自定义bridge网络

## 📈 性能指标

### 扫描性能
- 小型合约 (<100行): <30秒
- 中型合约 (100-1000行): 1-3分钟
- 大型合约 (>1000行): 3-10分钟

### 系统资源
- 内存使用: 2-4GB (峰值)
- 磁盘空间: 10-20GB (含数据库)
- CPU使用: 中等 (AI分析时较高)

## 🔒 安全特性

### 数据安全
- 所有敏感数据加密存储
- API密钥环境变量管理
- 数据库连接SSL/TLS
- 审计日志完整记录

### 访问控制
- API密钥认证
- 基于角色的访问控制
- 请求速率限制
- IP白名单支持

### 合规性
- GDPR数据保护
- 审计日志保留90天
- 数据加密传输
- 定期安全扫描

## 🧪 测试验证

### 健康检查
```bash
# 检查所有服务健康状态
./healthcheck.sh

# 输出示例:
# ✅ AI安全引擎: Healthy
# ✅ 智能合约分析器: Healthy
# ✅ 漏洞数据库: Healthy
# ✅ 向量数据库: Healthy
# ✅ Web仪表板: Healthy
# ✅ 监控系统: Healthy
```

### 功能测试
```bash
# 运行完整测试套件
./test.sh

# 测试包括:
# 1. API端点测试
# 2. 智能合约扫描测试
# 3. AI分析功能测试
# 4. 报告生成测试
# 5. 性能基准测试
```

## 📝 验收清单

### ✅ 核心功能完成
- [x] AI安全引擎实现
- [x] 智能合约静态分析
- [x] 漏洞数据库集成
- [x] 向量语义搜索
- [x] 自动化报告生成
- [x] Web管理界面
- [x] 监控系统

### ✅ 技术标准
- [x] Docker Compose配置
- [x] 健康检查配置
- [x] 环境变量管理
- [x] 无硬编码密码
- [x] 镜像版本锁定
- [x] 完整文档

### ✅ 安全标准
- [x] 数据加密存储
- [x] API认证机制
- [x] 访问控制
- [x] 审计日志
- [x] 合规性支持

## 🚨 故障排除

### 常见问题

**Q: 服务启动失败**
```bash
# 检查日志
docker-compose logs ai-security-engine

# 重启服务
docker-compose restart ai-security-engine
```

**Q: AI分析功能不可用**
```bash
# 检查API密钥配置
docker-compose exec ai-security-engine env | grep API_KEY

# 测试API连接
curl http://localhost:8000/api/health
```

**Q: 数据库连接问题**
```bash
# 检查数据库状态
docker-compose ps vulnerability-database

# 查看数据库日志
docker-compose logs vulnerability-database
```

### 监控告警
- 服务健康状态: http://localhost:9090/alerts
- 系统资源使用: http://localhost:3001/dashboards
- API性能指标: http://localhost:9090/graph

## 📞 支持与维护

### 维护任务
```bash
# 每日维护
./scripts/daily-maintenance.sh

# 数据库备份
./scripts/backup-database.sh

# 日志清理
./scripts/cleanup-logs.sh
```

### 更新升级
```bash
# 拉取最新镜像
docker-compose pull

# 重启服务
docker-compose up -d --force-recreate
```

## 📄 许可证
MIT License

## 🤝 贡献指南
欢迎提交Issue和Pull Request。请确保代码符合项目编码规范并通过所有测试。

## 🎯 项目状态
**开发完成** ✅
- 所有核心功能实现
- 完整测试通过
- 文档齐全
- 准备生产部署

**下一步计划** 🚀
- 集成更多AI模型
- 支持更多区块链平台
- 添加实时监控告警
- 优化性能基准