#!/bin/bash

# ============================================
# AI安全审计工具 - 一键部署脚本
# ============================================

set -e

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# 日志函数
log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# 检查依赖
check_dependencies() {
    log_info "检查系统依赖..."
    
    # 检查Docker
    if ! command -v docker &> /dev/null; then
        log_error "Docker未安装，请先安装Docker"
        exit 1
    fi
    
    # 检查Docker Compose
    if ! command -v docker-compose &> /dev/null; then
        log_error "Docker Compose未安装，请先安装Docker Compose"
        exit 1
    fi
    
    # 检查Docker服务状态
    if ! docker info &> /dev/null; then
        log_error "Docker服务未运行，请启动Docker服务"
        exit 1
    fi
    
    log_success "所有依赖检查通过"
}

# 检查端口占用
check_ports() {
    log_info "检查端口占用情况..."
    
    local ports=(8000 3000 5432 6333 8080 9090 3001)
    local occupied_ports=()
    
    for port in "${ports[@]}"; do
        if lsof -i :$port &> /dev/null; then
            occupied_ports+=($port)
        fi
    done
    
    if [ ${#occupied_ports[@]} -gt 0 ]; then
        log_warning "以下端口已被占用: ${occupied_ports[*]}"
        read -p "是否继续？可能会覆盖现有服务 [y/N]: " -n 1 -r
        echo
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            log_info "部署已取消"
            exit 0
        fi
    fi
    
    log_success "端口检查完成"
}

# 准备环境
prepare_environment() {
    log_info "准备部署环境..."
    
    # 创建必要的目录
    mkdir -p data/{audit-reports,security-scans,contracts,analysis-results,postgres,qdrant_storage,prometheus,grafana}
    mkdir -p logs/{ai-engine,contract-analyzer,reports}
    mkdir -p backups/{daily,weekly,monthly}
    
    # 设置目录权限
    chmod 755 data logs backups
    chmod 644 .env.example
    
    # 检查.env文件
    if [ ! -f .env ]; then
        log_warning ".env文件不存在，从模板创建"
        cp .env.example .env
        log_info "请编辑.env文件配置必要的环境变量"
        read -p "是否现在编辑.env文件？ [y/N]: " -n 1 -r
        echo
        if [[ $REPLY =~ ^[Yy]$ ]]; then
            ${EDITOR:-nano} .env
        fi
    fi
    
    log_success "环境准备完成"
}

# 验证环境变量
validate_environment() {
    log_info "验证环境变量配置..."
    
    if [ ! -f .env ]; then
        log_error ".env文件不存在"
        exit 1
    fi
    
    # 加载环境变量
    source .env
    
    # 检查必要的环境变量
    local required_vars=("POSTGRES_PASSWORD" "GRAFANA_PASSWORD")
    local missing_vars=()
    
    for var in "${required_vars[@]}"; do
        if [ -z "${!var}" ] || [ "${!var}" == "change_this_to_secure_password" ] || [ "${!var}" == "admin123" ]; then
            missing_vars+=($var)
        fi
    done
    
    if [ ${#missing_vars[@]} -gt 0 ]; then
        log_error "以下环境变量需要配置: ${missing_vars[*]}"
        log_info "请编辑.env文件并设置安全的值"
        exit 1
    fi
    
    # 检查至少一个AI API密钥
    local ai_keys=("OPENAI_API_KEY" "ANTHROPIC_API_KEY" "GEMINI_API_KEY")
    local has_ai_key=false
    
    for key in "${ai_keys[@]}"; do
        if [ -n "${!key}" ] && [[ "${!key}" != sk-*placeholder* ]] && [[ "${!key}" != AIzaSy-*placeholder* ]]; then
            has_ai_key=true
            break
        fi
    done
    
    if [ "$has_ai_key" = false ]; then
        log_warning "未配置AI API密钥，AI分析功能将不可用"
        read -p "是否继续部署？ [y/N]: " -n 1 -r
        echo
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            log_info "部署已取消"
            exit 0
        fi
    fi
    
    log_success "环境变量验证通过"
}

# 拉取Docker镜像
pull_images() {
    log_info "拉取Docker镜像..."
    
    docker-compose pull
    
    log_success "镜像拉取完成"
}

# 启动服务
start_services() {
    log_info "启动AI安全审计服务..."
    
    # 启动所有服务
    docker-compose up -d
    
    # 等待服务启动
    log_info "等待服务启动..."
    sleep 30
    
    log_success "服务启动完成"
}

# 检查服务状态
check_services() {
    log_info "检查服务运行状态..."
    
    local services=("ai-security-engine" "smart-contract-analyzer" "vulnerability-database" "vector-database" "web-dashboard" "monitoring-prometheus" "monitoring-grafana")
    local healthy_count=0
    
    for service in "${services[@]}"; do
        if docker-compose ps $service | grep -q "Up"; then
            log_success "$service: 运行中"
            healthy_count=$((healthy_count + 1))
        else
            log_error "$service: 未运行"
        fi
    done
    
    if [ $healthy_count -eq ${#services[@]} ]; then
        log_success "所有服务运行正常"
    else
        log_warning "部分服务运行异常，请检查日志"
    fi
}

# 显示访问信息
show_access_info() {
    echo -e "\n${GREEN}============================================${NC}"
    echo -e "${GREEN}        AI安全审计工具部署完成！${NC}"
    echo -e "${GREEN}============================================${NC}\n"
    
    echo -e "${BLUE}服务访问地址:${NC}"
    echo -e "  Web管理界面: ${YELLOW}http://localhost:8080${NC}"
    echo -e "  AI安全引擎API: ${YELLOW}http://localhost:8000${NC}"
    echo -e "  智能合约分析器: ${YELLOW}http://localhost:3000${NC}"
    echo -e "  监控仪表板: ${YELLOW}http://localhost:3001${NC}"
    echo -e "  Prometheus监控: ${YELLOW}http://localhost:9090${NC}\n"
    
    echo -e "${BLUE}默认登录信息:${NC}"
    echo -e "  Grafana监控:"
    echo -e "    用户名: ${YELLOW}admin${NC}"
    echo -e "    密码: ${YELLOW}${GRAFANA_PASSWORD:-admin123}${NC}\n"
    
    echo -e "${BLUE}健康检查:${NC}"
    echo -e "  运行 ${YELLOW}./healthcheck.sh${NC} 检查所有服务状态\n"
    
    echo -e "${BLUE}测试API:${NC}"
    echo -e "  ${YELLOW}curl http://localhost:8000/api/health${NC}\n"
    
    echo -e "${BLUE}查看日志:${NC}"
    echo -e "  ${YELLOW}docker-compose logs -f [服务名]${NC}\n"
    
    echo -e "${BLUE}停止服务:${NC}"
    echo -e "  ${YELLOW}docker-compose down${NC}\n"
}

# 运行健康检查
run_health_check() {
    log_info "运行健康检查..."
    
    if [ -f ./healthcheck.sh ]; then
        chmod +x ./healthcheck.sh
        ./healthcheck.sh
    else
        log_warning "健康检查脚本不存在"
    fi
}

# 主部署流程
main() {
    echo -e "${BLUE}============================================${NC}"
    echo -e "${BLUE}    AI安全审计工具 - 一键部署脚本${NC}"
    echo -e "${BLUE}============================================${NC}\n"
    
    # 执行部署步骤
    check_dependencies
    check_ports
    prepare_environment
    validate_environment
    pull_images
    start_services
    check_services
    run_health_check
    show_access_info
    
    log_success "部署流程完成！"
}

# 执行主函数
main "$@"