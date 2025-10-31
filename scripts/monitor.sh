#!/bin/bash
# Simple VM monitoring script (one-shot)
# Checks CPU, RAM, logged-in users, uptime, dangerous command (rm -rf)
# Sends alert mail via Gmail if any threshold exceeded

TO="harishhamad22@gmail.com"
SUBJECT="🚨 VM ALERT from $(hostname)"
LOGFILE="/var/log/vm_monitor.log"

CPU_THRESHOLD=1.5   # load average > 1.5 (~60%)
RAM_THRESHOLD=60    # percent

timestamp(){ date +"%Y-%m-%d %H:%M:%S"; }

send_mail(){
    echo -e "Subject: $1\n\n$2" | /usr/bin/msmtp "$TO"
    echo "$(timestamp) : Email sent: $1" >> "$LOGFILE"
}

ALERT_MSG="System: $(hostname)
Time: $(timestamp)

CPU Load: $(awk '{print $1}' /proc/loadavg)
RAM Used: $(free | awk '/Mem/ {printf "%.0f", $3/$2*100}')

Users Logged In:
$(who)

Uptime: $(uptime -p)
"

ALERT=0

# 1️⃣ CPU check
CPU_LOAD=$(awk '{print $1}' /proc/loadavg)
awk -v load="$CPU_LOAD" -v limit="$CPU_THRESHOLD" 'BEGIN{if(load>limit) exit 1}'
[ $? -eq 1 ] && ALERT_MSG+="\n⚠️ CPU above threshold ($CPU_THRESHOLD)\n" && ALERT=1

# 2️⃣ RAM check
RAM_USED=$(free | awk '/Mem/ {printf "%.0f", $3/$2*100}')
[ "$RAM_USED" -gt "$RAM_THRESHOLD" ] && ALERT_MSG+="\n⚠️ RAM above threshold ($RAM_THRESHOLD%)\n" && ALERT=1

# 3️⃣ Root login
ROOT_LOGIN=$(who | grep '^root' || true)
[ -n "$ROOT_LOGIN" ] && ALERT_MSG+="\n⚠️ Root user logged in:\n$ROOT_LOGIN\n" && ALERT=1

# 4️⃣ Dangerous command detection (rm -rf)
DANGEROUS=$(ps -eo user,tty,cmd | grep "[r]m -rf" || true)
[ -n "$DANGEROUS" ] && ALERT_MSG+="\n🚨 Dangerous command running:\n$DANGEROUS\n" && ALERT=1

# Send mail if any alert
[ $ALERT -eq 1 ] && send_mail "$SUBJECT" "$ALERT_MSG"

# Log system info
echo "$(timestamp) : Checked system | CPU:$CPU_LOAD RAM:$RAM_USED% Users:$(who | wc -l)" >> "$LOGFILE"

exit 0

