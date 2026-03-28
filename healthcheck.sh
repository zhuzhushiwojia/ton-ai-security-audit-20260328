#!/bin/bash

# ============================================
# AI安全审计工具 - 健康检查脚本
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

# 检查服务状态
check_service_status() {
    local service_name=$1
    local container_name=$2
    local health_endpoint=$3
    
    log_info "检查 $service_name 状态..."
    
    # 检查容器是否运行
    if ! docker ps --format "table {{.Names}}\t{{.Status}}" | grep -q "$container_name"; then
        log_error "$service_name: 容器未运行"
        return 1
    fi
    
    # 检查健康状态
    if [ -n "$health_endpoint" ]; then
        if curl -s -f "$health_endpoint" > /dev/null; then
            log_success "$service_name: 健康"
            return 0
        else
            log_error "$service_name: 健康检查失败"
            return 1
        fi
    else
        # 如果没有健康端点，只检查容器状态
        if docker ps --format "table {{.Names}}\t{{.Status}}" | grep "$container_name" | grep -q "Up"; then
            log_success "$service_name: 运行中"
            return 0
        else
            log_error "$service_name: 运行异常"
            return 1
        fi
    fi
}

# 检查端口监听
check_port_listening() {
    local port=$1
    local service_name=$2
    
    log_info "检查 $service_name 端口 $port..."
    
    if lsof -i :$port > /dev/null 2>&1; then
        log_success "$service_name: 端口 $port 监听正常"
        return 0
    else
        log_error "$service_name: 端口 $port 未监听"
        return 1
    fi
}

# 检查磁盘空间
check_disk_space() {
    local path=$1
    local threshold=${2:-10} # 默认10%阈值
    
    log_info "检查磁盘空间 ($path)..."
    
    local usage=$(df "$path" | tail -1 | awk '{print $5}' | sed 's/%//')
    
    if [ "$usage" -lt "$threshold" ]; then
        log_success "磁盘空间充足: $usage% 使用率"
        return 0
    elif [ "$usage" -lt 90 ]; then
        log_warning "磁盘空间警告: $usage% 使用率"
        return 1
    else
        log_error "磁盘空间不足: $usage% 使用率"
        return 2
    fi
}

# 检查内存使用
check_memory_usage() {
    log_info "检查内存使用..."
    
    local total_mem=$(free -m | awk '/^Mem:/{print $2}')
    local used_mem=$(free -m | awk '/^Mem:/{print $3}')
    local usage_percent=$((used_mem * 100 / total_mem))
    
    if [ "$usage_percent" -lt 80 ]; then
        log_success "内存使用正常: $usage_percent% ($used_mem MB/$total_mem MB)"
        return 0
    elif [ "$usage_percent" -lt 95 ]; then
        log_warning "内存使用较高: $usage_percent% ($used_mem MB/$total_mem MB)"
        return 1
    else
        log_error "内存使用过高: $usage_percent% ($used_mem MB/$total_mem MB)"
        return 2
    fi
}

# 检查CPU使用
check_cpu_usage() {
    log_info "检查CPU使用..."
    
    local cpu_usage=$(top -bn1 | grep "Cpu(s)" | awk '{print $2}' | cut -d'%' -f1)
    local cpu_usage_int=${cpu_usage%.*}
    
    if [ "$cpu_usage_int" -lt 80 ]; then
        log_success "CPU使用正常: $cpu_usage%"
        return 0
    elif [ "$cpu_usage_int" -lt 95 ]; then
        log_warning "CPU使用较高: $cpu_usage%"
        return 1
    else
        log_error "CPU使用过高: $cpu_usage%"
        return 2
    fi
}

# 检查网络连接
check_network_connectivity() {
    local service=$1
    local host=$2
    local port=$3
    
    log_info "检查 $service 网络连接 ($host:$port)..."
    
    if nc -z -w 5 "$host" "$port" > /dev/null 2>&1; then
        log_success "$service: 网络连接正常"
        return 0
    else
        log_error "$service: 网络连接失败"
        return 1
    fi
}

# 检查API端点
check_api_endpoints() {
    log_info "检查API端点..."
    
    local endpoints=(
        "http://localhost:8000/api/health"
        "http://localhost:3000/api/health"
        "http://localhost:9090/-/healthy"
        "http://localhost:3001/api/health"
    )
    
    local failed_endpoints=()
    
    for endpoint in "${endpoints[@]}"; do
        if curl -s -f "$endpoint" > /dev/null; then
            log_success "API端点正常: $endpoint"
        else
            log_error "API端点失败: $endpoint"
            failed_endpoints+=("$endpoint")
        fi
    done
    
    if [ ${#failed_endpoints[@]} -eq 0 ]; then
        log_success "所有API端点检查通过"
        return 0
    else
        log_error "部分API端点检查失败: ${failed_endpoints[*]}"
        return 1
    fi
}

# 检查日志错误
check_log_errors() {
    log_info "检查服务日志..."
    
    local services=("ai-security-engine" "smart-contract-analyzer" "vulnerability-database")
    local error_found=false
    
    for service in "${services[@]}"; do
        log_info "检查 $service 日志..."
        
        # 检查最近10行日志中的错误
        local errors=$(docker-compose logs --tail=10 "$service" 2>/dev/null | grep -i "error\|exception\|failed\|crash" || true)
        
        if [ -n "$errors" ]; then
            log_warning "$service 日志中发现错误:"
            echo "$errors" | while read line; do
                echo "  $line"
            done
            error_found=true
        else
            log_success "$service: 日志正常"
        fi
    done
    
    if [ "$error_found" = true ]; then
        return 1
    else
        return 0
    fi
}

# 生成健康报告
generate_health_report() {
    local timestamp=$(date +"%Y-%m-%d %H:%M:%S")
    
    echo -e "\n${BLUE}============================================${NC}"
    echo -e "${BLUE}        AI安全审计工具 - 健康检查报告${NC}"
    echo -e "${BLUE}============================================${NC}"
    echo -e "检查时间: $timestamp"
    echo -e "主机名: $(hostname)"
    echo -e "系统: $(uname -s) $(uname -r)"
    echo -e "${BLUE}============================================${NC}\n"
}

# 主健康检查流程
main() {
    echo -e "${BLUE}============================================${NC}"
    echo -e "${BLUE}    AI安全审计工具 - 健康检查${NC}"
    echo -e "${BLUE}============================================${NC}\n"
    
    # 生成报告头
    generate_health_report
    
    # 检查计数器
    local total_checks=0
    local passed_checks=0
    local warning_checks=0
    local failed_checks=0
    
    # 检查服务状态
    log_info "开始检查服务状态..."
    
    # AI安全引擎
    if check_service_status "AI安全引擎" "ai-security-engine" "http://localhost:8000/api/health"; then
        ((passed_checks++))
    else
        ((failed_checks++))
    fi
    ((total_checks++))
    
    # 智能合约分析器
    if check_service_status "智能合约分析器" "smart-contract-analyzer" "http://localhost:3000/api/health"; then
        ((passed_checks++))
    else
        ((failed_checks++))
    fi
    ((total_checks++))
    
    # 漏洞数据库
    if check_service_status "漏洞数据库" "vulnerability-database" ""; then
        ((passed_checks++))
    else
        ((failed_checks++))
    fi
    ((total_checks++))
    
    # 向量数据库
    if check_service_status "向量数据库" "vector-database" "http://localhost:6333/readyz"; then
        ((passed_checks++))
    else
        ((failed_checks++))
    fi
    ((total_checks++))
    
    # Web仪表板
    if check_service_status "Web仪表板" "web-dashboard" "http://localhost:8080"; then
        ((passed_checks++))
    else
        ((failed_checks++))
    fi
    ((total_checks++))
    
    # Prometheus监控
    if check_service_status "Prometheus监控" "monitoring-prometheus" "http://localhost:9090/-/healthy"; then
        ((passed_checks++))
    else
        ((failed_checks++))
    fi
    ((total_checks++))
    
    # Grafana监控
    if check_service_status "Grafana监控" "monitoring-grafana" "http://localhost:3001/api/health"; then
        ((passed_checks++))
    else
        ((failed_checks++))
    fi
    ((total_checks++))
    
    # 检查端口监听
    log_info "\n开始检查端口监听..."
    
    local ports=(
        "8000:AI安全引擎"
        "3000:智能合约分析器"
        "5432:漏洞数据库"
        "6333:向量数据库"
        "8080:Web仪表板"
        "9090:Prometheus"
        "3001:Grafana"
    )
    
    for port_info in "${ports[@]}"; do
        local port=$(echo "$port_info" | cut -d':' -f1)
        local service=$(echo "$port_info" | cut -d':' -f2)
        
        if check_port_listening "$port" "$service"; then
            ((passed_checks++))
        else
            ((failed_checks++))
        fi
        ((total_checks++))
    done
    
    # 检查系统资源
    log_info "\n开始检查系统资源..."
    
    # 磁盘空间
    if check_disk_space "." 90; then
        case $? in
            0) ((passed_checks++)) ;;
            1) ((warning_checks++)) ;;
            2) ((failed_checks++)) ;;
        esac
    fi
    ((total_checks++))
    
    # 内存使用
    if check_memory_usage; then
        case $? in
            0) ((passed_checks++)) ;;
            1) ((warning_checks++)) ;;
            2) ((failed_checks++)) ;;
        esac
    fi
    ((total_checks++))
    
    # CPU使用
    if check_cpu_usage; then
        case $? in
            0) ((passed_checks++)) ;;
            1) ((warning_checks++)) ;;
            2) ((failed_checks++)) ;;
        esac
    fi
    ((total_checks++))
    
    # 检查API端点
    log_info "\n开始检查API端点..."
    if check_api_endpoints; then
        ((passed_checks++))
    else
        ((failed_checks++))
    fi
    ((total_checks++))
    
    # 检查日志错误
    log_info "\n开始检查服务日志..."
    if check_log_errors; then
        ((passed_checks++))
    else
        ((warning_checks++))
    fi
    ((total_checks++))
    
    # 生成总结报告
    echo -e "\n${BLUE}============================================${NC}"
    echo -e "${BLUE}               检查结果总结${NC}"
    echo -e "${BLUE}============================================${NC}"
    echo -e "总检查项: $total_checks"
    echo -e "通过: ${GREEN}$passed_checks${NC}"
    echo -e "警告: ${YELLOW}$warning_checks${NC}"
    echo -e "失败: ${RED}$failed_checks${NC}"
    echo -e "${BLUE}============================================${NC}"
    
    # 根据结果返回退出码
    if [ $failed_checks -eq 0 ]; then
        if [ $warning_checks -eq 0 ]; then
            log_success "\n✅ 所有检查通过，系统健康！"
            return 0
        else
            log_warning "\n⚠️  系统基本健康，但有警告项需要关注"
            return 1
        fi
    else
        log_error "\n❌ 系统存在故障，请检查失败项"
        return 2
    fi
}

# 执行主函数
main "$@"