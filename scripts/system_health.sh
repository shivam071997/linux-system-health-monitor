#!/usr/bin/env bash

set -Eeuo pipefail

# Linux System Health Monitor
# Project 01 - Linux Administration

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m'

OVERALL_STATUS="HEALTHY"

print_line() {
    printf '%s\n' "--------------------------------------------------"
}

check_status() {
    local name="$1"
    local value="$2"
    local threshold="$3"

    if (( value >= threshold )); then
        printf "${RED}[WARNING]${NC} %s: %s%%\n" "$name" "$value"
        OVERALL_STATUS="WARNING"
    else
        printf "${GREEN}[OK]${NC} %s: %s%%\n" "$name" "$value"
    fi
}

get_cpu_usage() {
    local idle1 total1 idle2 total2

    read -r idle1 total1 < <(
        awk '/^cpu / {
            idle=$5
            total=0
            for(i=2;i<=NF;i++) total+=$i
            print idle, total
        }' /proc/stat
    )

    sleep 1

    read -r idle2 total2 < <(
        awk '/^cpu / {
            idle=$5
            total=0
            for(i=2;i<=NF;i++) total+=$i
            print idle, total
        }' /proc/stat
    )

    awk -v i1="$idle1" -v t1="$total1" \
        -v i2="$idle2" -v t2="$total2" \
        'BEGIN {
            dt=t2-t1
            di=i2-i1
            if (dt <= 0) print 0
            else printf "%.0f", (100*(dt-di)/dt)
        }'
}

get_memory_usage() {
    free | awk '/^Mem:/ {
        if ($2 == 0) print 0
        else printf "%.0f", (($2-$7)/$2)*100
    }'
}

get_disk_usage() {
    df -P / | awk 'NR==2 {
        gsub(/%/, "", $5)
        print $5
    }'
}

get_os_name() {
    . /etc/os-release
    echo "$PRETTY_NAME"
}

print_line
echo -e "${BLUE}         LINUX SYSTEM HEALTH MONITOR${NC}"
print_line

echo ""
echo "SYSTEM INFORMATION"
echo "Operating System : $(get_os_name)"
echo "Hostname         : $(hostname)"
echo "Uptime           : $(uptime -p)"
echo "Date             : $(date)"

print_line

echo ""
echo "RESOURCE UTILIZATION"

CPU_USAGE=$(get_cpu_usage)
MEMORY_USAGE=$(get_memory_usage)
DISK_USAGE=$(get_disk_usage)

check_status "CPU Usage" "$CPU_USAGE" 80
check_status "Memory Usage" "$MEMORY_USAGE" 85
check_status "Disk Usage" "$DISK_USAGE" 80

print_line

echo ""
echo "TOP 5 CPU-CONSUMING PROCESSES"

ps -eo pid,comm,%cpu,%mem --sort=-%cpu | sed -n '1,6p'

print_line

echo ""
echo "OVERALL SYSTEM STATUS"

if [[ "$OVERALL_STATUS" == "HEALTHY" ]]; then
    echo -e "${GREEN}SYSTEM STATUS: HEALTHY${NC}"
else
    echo -e "${YELLOW}SYSTEM STATUS: WARNING${NC}"
fi

print_line

echo ""
echo "Monitoring completed successfully."
