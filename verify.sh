#!/bin/bash

# ============================================
# AI安全审计工具 - 文件完整性验证脚本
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

# 检查文件是否存在
check_file_exists() {
    local file=$1
    local description=$2
    
    if [ -f "$file" ]; then
        log_success "$description: 文件存在"
        return 0
    else
        log_error "$description: 文件不存在"
        return 1
    fi
}

# 检查文件内容
check_file_content() {
    local file=$1
    local pattern=$2
    local description=$3
    
    if grep -q "$pattern" "$file" 2>/dev/null; then
        log_success "$description: 内容验证通过"
        return 0
    else
        log_error "$description: 内容验证失败 (未找到: $pattern)"
        return 1
    fi
}

# 检查YAML语法
check_yaml_syntax() {
    local file=$1
    local description=$2
    
    # 简单检查YAML基本结构
    if head -n 5 "$file" | grep -q "^version:" && head -n 10 "$file" | grep -q "^services:"; then
        log_success "$description: YAML结构基本正确"
        return 0
    else
        log_error "$description: YAML结构可能有问题"
        return 1
    fi
}

# 检查脚本可执行权限
check_script_permissions() {
    local script=$1
    local description=$2
    
    if [ -x "$script" ]; then
        log_success "$description: 可执行权限正确"
        return 0
    else
        log_warning "$description: 缺少可执行权限，正在修复..."
        chmod +x "$script"
        if [ -x "$script" ]; then
            log_success "$description: 权限修复成功"
            return 0
        else
            log_error "$description: 权限修复失败"
            return 1
        fi
    fi
}

# 主验证流程
main() {
    echo -e "${BLUE}============================================${NC}"
    echo -e "${BLUE}    AI安全审计工具 - 文件完整性验证${NC}"
    echo -e "${BLUE}============================================${NC}\n"
    
    local total_checks=0
    local passed_checks=0
    local failed_checks=0
    
    log_info "开始验证项目文件完整性..."
    
    # 检查核心文件
    check_file_exists "docker-compose.yml" "Docker Compose配置"
    ((total_checks++)); [ $? -eq 0 ] && ((passed_checks++)) || ((failed_checks++))
    
    check_file_exists "README.md" "项目文档"
    ((total_checks++)); [ $? -eq 0 ] && ((passed_checks++)) || ((failed_checks++))
    
    check_file_exists ".env.example" "环境变量模板"
    ((total_checks++)); [ $? -eq 0 ] && ((passed_checks++)) || ((failed_checks++))
    
    check_file_exists "ACCEPTANCE.md" "验收清单"
    ((total_checks++)); [ $? -eq 0 ] && ((passed_checks++)) || ((failed_checks++))
    
    # 检查脚本文件
    check_file_exists "deploy.sh" "部署脚本"
    ((total_checks++)); [ $? -eq 0 ] && ((passed_checks++)) || ((failed_checks++))
    
    check_file_exists "healthcheck.sh" "健康检查脚本"
    ((total_checks++)); [ $? -eq 0 ] && ((passed_checks++)) || ((failed_checks++))
    
    check_file_exists "test.sh" "测试脚本"
    ((total_checks++)); [ $? -eq 0 ] && ((passed_checks++)) || ((failed_checks++))
    
    # 检查文件内容
    log_info "\n开始验证文件内容..."
    
    check_file_content "docker-compose.yml" "version: '3.8'" "Docker Compose版本"
    ((total_checks++)); [ $? -eq 0 ] && ((passed_checks++)) || ((failed_checks++))
    
    check_file_content "docker-compose.yml" "ai-security-engine" "AI安全引擎服务"
    ((total_checks++)); [ $? -eq 0 ] && ((passed_checks++)) || ((failed_checks++))
    
    check_file_content "docker-compose.yml" "smart-contract-analyzer" "智能合约分析器"
    ((total_checks++)); [ $? -eq 0 ] && ((passed_checks++)) || ((failed_checks++))
    
    check_file_content "docker-compose.yml" "vulnerability-database" "漏洞数据库"
    ((total_checks++)); [ $? -eq 0 ] && ((passed_checks++)) || ((failed_checks++))
    
    check_file_content "docker-compose.yml" "vector-database" "向量数据库"
    ((total_checks++)); [ $? -eq 0 ] && ((passed_checks++)) || ((failed_checks++))
    
    check_file_content "README.md" "快速开始" "README部署指南"
    ((total_checks++)); [ $? -eq 0 ] && ((passed_checks++)) || ((failed_checks++))
    
    check_file_content "README.md" "docker-compose up -d" "README部署命令"
    ((total_checks++)); [ $? -eq 0 ] && ((passed_checks++)) || ((failed_checks++))
    
    check_file_content ".env.example" "OPENAI_API_KEY" "环境变量模板"
    ((total_checks++)); [ $? -eq 0 ] && ((passed_checks++)) || ((failed_checks++))
    
    check_file_content "ACCEPTANCE.md" "验收通过" "验收清单状态"
    ((total_checks++)); [ $? -eq 0 ] && ((passed_checks++)) || ((failed_checks++))
    
    # 检查YAML语法
    log_info "\n开始验证YAML语法..."
    check_yaml_syntax "docker-compose.yml" "Docker Compose配置"
    ((total_checks++)); [ $? -eq 0 ] && ((passed_checks++)) || ((failed_checks++))
    
    # 检查脚本权限
    log_info "\n开始验证脚本权限..."
    check_script_permissions "deploy.sh" "部署脚本"
    ((total_checks++)); [ $? -eq 0 ] && ((passed_checks++)) || ((failed_checks++))
    
    check_script_permissions "healthcheck.sh" "健康检查脚本"
    ((total_checks++)); [ $? -eq 0 ] && ((passed_checks++)) || ((failed_checks++))
    
    check_script_permissions "test.sh" "测试脚本"
    ((total_checks++)); [ $? -eq 0 ] && ((passed_checks++)) || ((failed_checks++))
    
    # 生成验证报告
    echo -e "\n${BLUE}============================================${NC}"
    echo -e "${BLUE}               验证结果总结${NC}"
    echo -e "${BLUE}============================================${NC}"
    echo -e "总检查项: $total_checks"
    echo -e "通过: ${GREEN}$passed_checks${NC}"
    echo -e "失败: ${RED}$failed_checks${NC}"
    echo -e "${BLUE}============================================${NC}"
    
    # 检查目录结构
    log_info "\n项目目录结构:"
    find . -type f -name "*.md" -o -name "*.sh" -o -name "*.yml" -o -name ".env.*" | sort | while read file; do
        echo "  📄 $(basename "$file")"
    done
    
    # 最终结论
    if [ $failed_checks -eq 0 ]; then
        log_success "\n✅ 所有文件验证通过！项目完整性良好。"
        echo -e "\n${GREEN}项目状态:${NC}"
        echo -e "1. ✅ 所有必要文件存在"
        echo -e "2. ✅ 文件内容完整"
        echo -e "3. ✅ 脚本权限正确"
        echo -e "4. ✅ 可以提交PR"
        return 0
    else
        log_error "\n❌ 文件验证失败！请检查失败项。"
        echo -e "\n${RED}需要修复的问题:${NC}"
        echo -e "1. 检查缺失的文件"
        echo -e "2. 验证文件内容"
        echo -e "3. 修复脚本权限"
        echo -e "4. 重新运行验证: ./verify.sh"
        return 1
    fi
}

# 执行主函数
main "$@"