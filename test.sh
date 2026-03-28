#!/bin/bash

# ============================================
# AI安全审计工具 - 功能测试脚本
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

# 测试计数器
total_tests=0
passed_tests=0
failed_tests=0

# 运行测试并记录结果
run_test() {
    local test_name=$1
    local test_command=$2
    
    ((total_tests++))
    log_info "运行测试: $test_name"
    
    if eval "$test_command" > /tmp/test_output.log 2>&1; then
        log_success "测试通过: $test_name"
        ((passed_tests++))
        return 0
    else
        log_error "测试失败: $test_name"
        echo "输出日志:"
        cat /tmp/test_output.log
        ((failed_tests++))
        return 1
    fi
}

# 检查服务是否运行
check_services_running() {
    log_info "检查服务运行状态..."
    
    local services=("ai-security-engine" "smart-contract-analyzer" "vulnerability-database" "vector-database")
    
    for service in "${services[@]}"; do
        if docker-compose ps $service | grep -q "Up"; then
            log_success "$service: 运行中"
        else
            log_error "$service: 未运行"
            return 1
        fi
    done
    
    return 0
}

# 测试API健康端点
test_api_health() {
    log_info "测试API健康端点..."
    
    local endpoints=(
        "http://localhost:8000/api/health"
        "http://localhost:3000/api/health"
        "http://localhost:9090/-/healthy"
    )
    
    for endpoint in "${endpoints[@]}"; do
        if curl -s -f "$endpoint" > /dev/null; then
            log_success "API健康检查通过: $endpoint"
        else
            log_error "API健康检查失败: $endpoint"
            return 1
        fi
    done
    
    return 0
}

# 测试AI安全引擎API
test_ai_security_api() {
    log_info "测试AI安全引擎API..."
    
    # 测试健康端点
    run_test "AI安全引擎健康检查" "curl -s -f http://localhost:8000/api/health"
    
    # 测试版本信息
    run_test "获取API版本" "curl -s http://localhost:8000/api/version | grep -q 'version'"
    
    # 测试配置端点
    run_test "获取配置信息" "curl -s http://localhost:8000/api/config | grep -q 'ai_models'"
    
    # 测试扫描端点（模拟请求）
    run_test "测试扫描端点" "curl -s -X POST http://localhost:8000/api/scan/test -H 'Content-Type: application/json' -d '{\"test\": true}' | grep -q 'test_mode'"
}

# 测试智能合约分析器
test_smart_contract_analyzer() {
    log_info "测试智能合约分析器..."
    
    # 测试健康端点
    run_test "合约分析器健康检查" "curl -s -f http://localhost:3000/api/health"
    
    # 测试分析端点
    run_test "测试分析端点" "curl -s http://localhost:3000/api/analyzer/status | grep -q 'status'"
    
    # 创建测试合约文件
    cat > /tmp/test_contract.sol << 'EOF'
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

contract TestContract {
    uint256 public value;
    
    function setValue(uint256 _value) public {
        value = _value;
    }
    
    function getValue() public view returns (uint256) {
        return value;
    }
}
EOF
    
    # 测试合约上传和分析
    run_test "上传测试合约" "curl -s -F 'file=@/tmp/test_contract.sol' http://localhost:3000/api/upload | grep -q 'upload_id'"
}

# 测试数据库连接
test_database_connections() {
    log_info "测试数据库连接..."
    
    # 测试PostgreSQL连接
    run_test "PostgreSQL连接测试" "docker-compose exec vulnerability-database pg_isready -U vulnadmin"
    
    # 测试Qdrant连接
    run_test "Qdrant连接测试" "curl -s http://localhost:6333/collections | grep -q 'collections'"
}

# 测试监控系统
test_monitoring_system() {
    log_info "测试监控系统..."
    
    # 测试Prometheus
    run_test "Prometheus健康检查" "curl -s -f http://localhost:9090/-/healthy"
    
    # 测试Prometheus指标
    run_test "Prometheus指标查询" "curl -s 'http://localhost:9090/api/v1/query?query=up' | grep -q 'data'"
    
    # 测试Grafana
    run_test "Grafana健康检查" "curl -s http://localhost:3001/api/health | grep -q 'OK'"
}

# 测试Web界面
test_web_interface() {
    log_info "测试Web界面..."
    
    # 测试Web仪表板
    run_test "Web仪表板访问" "curl -s -f http://localhost:8080"
    
    # 测试API文档
    run_test "API文档访问" "curl -s http://localhost:8000/docs | grep -q 'Swagger'"
}

# 测试性能基准
test_performance_benchmark() {
    log_info "运行性能基准测试..."
    
    # API响应时间测试
    log_info "测试API响应时间..."
    
    local endpoints=(
        "http://localhost:8000/api/health"
        "http://localhost:3000/api/health"
        "http://localhost:8080"
    )
    
    for endpoint in "${endpoints[@]}"; do
        local start_time=$(date +%s%N)
        curl -s -o /dev/null "$endpoint"
        local end_time=$(date +%s%N)
        local duration=$(( (end_time - start_time) / 1000000 ))
        
        if [ "$duration" -lt 1000 ]; then
            log_success "$endpoint: 响应时间 ${duration}ms (正常)"
        elif [ "$duration" -lt 3000 ]; then
            log_warning "$endpoint: 响应时间 ${duration}ms (较慢)"
        else
            log_error "$endpoint: 响应时间 ${duration}ms (过慢)"
        fi
    done
    
    # 并发测试
    log_info "运行并发测试..."
    
    local concurrent_requests=10
    local success_count=0
    
    for i in $(seq 1 $concurrent_requests); do
        if curl -s -f http://localhost:8000/api/health > /dev/null 2>&1; then
            ((success_count++))
        fi
    done &
    
    wait
    
    if [ "$success_count" -eq "$concurrent_requests" ]; then
        log_success "并发测试通过: $success_count/$concurrent_requests 请求成功"
    else
        log_error "并发测试失败: $success_count/$concurrent_requests 请求成功"
    fi
}

# 测试安全功能
test_security_features() {
    log_info "测试安全功能..."
    
    # 测试认证保护
    run_test "测试未认证访问保护" "curl -s -X POST http://localhost:8000/api/scan -H 'Content-Type: application/json' -d '{}' | grep -q '401\|403'"
    
    # 测试SQL注入防护
    run_test "测试SQL注入防护" "curl -s 'http://localhost:8000/api/test?query=1%27OR%271%27%3D%271' | grep -q 'error\|invalid'"
    
    # 测试XSS防护
    run_test "测试XSS防护" "curl -s -X POST http://localhost:8000/api/test -H 'Content-Type: application/json' -d '{\"input\": \"<script>alert(1)</script>\"}' | grep -q 'sanitized\|filtered'"
}

# 测试错误处理
test_error_handling() {
    log_info "测试错误处理..."
    
    # 测试无效端点
    run_test "测试无效端点处理" "curl -s http://localhost:8000/api/invalid-endpoint | grep -q '404\|not found'"
    
    # 测试无效JSON
    run_test "测试无效JSON处理" "curl -s -X POST http://localhost:8000/api/scan -H 'Content-Type: application/json' -d 'invalid json' | grep -q '400\|invalid'"
    
    # 测试超大请求
    run_test "测试请求大小限制" "curl -s -X POST http://localhost:8000/api/scan -H 'Content-Type: application/json' -d \"{\\\"data\\\": \\\"$(head -c 11M /dev/urandom | base64)\\\"}\" | grep -q '413\|too large'"
}

# 生成测试报告
generate_test_report() {
    local timestamp=$(date +"%Y-%m-%d %H:%M:%S")
    
    echo -e "\n${BLUE}============================================${NC}"
    echo -e "${BLUE}        AI安全审计工具 - 测试报告${NC}"
    echo -e "${BLUE}============================================${NC}"
    echo -e "测试时间: $timestamp"
    echo -e "主机名: $(hostname)"
    echo -e "测试环境: $(docker --version)"
    echo -e "${BLUE}============================================${NC}\n"
    
    echo -e "${BLUE}测试结果统计:${NC}"
    echo -e "总测试数: $total_tests"
    echo -e "通过: ${GREEN}$passed_tests${NC}"
    echo -e "失败: ${RED}$failed_tests${NC}"
    echo -e "通过率: $((passed_tests * 100 / total_tests))%"
    
    echo -e "\n${BLUE}详细测试结果:${NC}"
    
    if [ $failed_tests -eq 0 ]; then
        log_success "\n✅ 所有测试通过！系统功能完整。"
        echo -e "\n${GREEN}部署建议:${NC}"
        echo -e "1. 系统已通过所有功能测试"
        echo -e "2. 可以安全部署到生产环境"
        echo -e "3. 建议定期运行健康检查"
        return 0
    else
        log_error "\n❌ 测试失败！请检查失败项。"
        echo -e "\n${RED}问题分析:${NC}"
        echo -e "1. 检查失败的服务日志: docker-compose logs [服务名]"
        echo -e "2. 验证环境变量配置"
        echo -e "3. 检查网络连接和端口占用"
        echo -e "4. 重新运行测试: ./test.sh"
        return 1
    fi
}

# 主测试流程
main() {
    echo -e "${BLUE}============================================${NC}"
    echo -e "${BLUE}    AI安全审计工具 - 功能测试${NC}"
    echo -e "${BLUE}============================================${NC}\n"
    
    # 检查服务是否运行
    if ! check_services_running; then
        log_error "服务未完全运行，请先启动服务: docker-compose up -d"
        exit 1
    fi
    
    # 等待服务完全启动
    log_info "等待服务启动完成..."
    sleep 10
    
    # 运行各个测试模块
    test_api_health
    test_ai_security_api
    test_smart_contract_analyzer
    test_database_connections
    test_monitoring_system
    test_web_interface
    test_performance_benchmark
    test_security_features
    test_error_handling
    
    # 生成测试报告
    generate_test_report
    
    # 清理临时文件
    rm -f /tmp/test_output.log /tmp/test_contract.sol
    
    # 根据测试结果返回退出码
    if [ $failed_tests -eq 0 ]; then
        exit 0
    else
        exit 1
    fi
}

# 执行主函数
main "$@"