#!/system/bin/sh
# bring-up: keep dumping logs to /metadata so a hung boot can be inspected later.
# sync after every round: a forced power-off otherwise leaves zeroed pages behind.
# /metadata 可能比本服务晚挂载，每轮都确保目录存在
for i in $(seq 1 60); do mkdir -p /metadata/neo 2>/dev/null && break; sleep 1; done

# 第一次尽量早地抓一份"干净"的内核日志（去掉 avc/audit 噪音），
# 否则环形缓冲会被 SELinux 审计刷屏，早期 ADSP/remoteproc 的启动行就丢了。
dmesg | grep -vE "avc:|audit\(|type=1400" > /metadata/neo/dmesg_early.txt 2>/dev/null
sync

# 自证：留下"这次启动的唯一 id + 启动到第几秒"，避免再用文件 mtime 猜
{
    echo "boot_id=$(cat /proc/sys/kernel/random/boot_id 2>/dev/null)"
    echo "uptime=$(cut -d' ' -f1 /proc/uptime 2>/dev/null)"
    echo "reason=$(getprop sys.boot.reason 2>/dev/null)"
    echo "flavor=$(getprop ro.build.flavor 2>/dev/null)"
} >> /metadata/neo/run.txt 2>/dev/null
sync

while true; do
    mkdir -p /metadata/neo 2>/dev/null
    dmesg | grep -vE "avc:|audit\(|type=1400" > /metadata/neo/dmesg_clean.txt 2>/dev/null
    dmesg > /metadata/neo/dmesg.txt 2>/dev/null
    logcat -d -b all > /metadata/neo/logcat.txt 2>/dev/null
    getprop > /metadata/neo/getprop.txt 2>/dev/null
    ps -A > /metadata/neo/ps.txt 2>/dev/null
    # 音频/ADSP 相关的关键状态，单独存一份便于快速定位
    {
        echo "== /proc/asound/cards"; cat /proc/asound/cards 2>/dev/null
        echo "== remoteproc state"; for f in /sys/class/remoteproc/remoteproc*/state; do echo "$f: $(cat $f 2>/dev/null)"; done
        echo "== gpr/spf dmesg"; dmesg | grep -iE "gpr|spf|adsp|servreg|remoteproc" | tail -60
        echo "== PD/ADSP 守护进程（ps 快照）"; ps -A | grep -E "pd-mapper|pm-service|adsprpcd|audioadsprpcd"
        # ps 只是瞬时快照；init.svc.* 会保留 stopped/crashed 状态，能区分"没触发"和"启动即闪退"
        echo "== init 服务状态"; getprop | grep -E "init\.svc\.(pd_mapper|adsprpcd|audioadsprpcd|pm_service|fastrpc)" 
        echo "== /vendor/dsp 挂载"; mount | grep -E "vendor/dsp|firmware_mnt"; ls /vendor/dsp 2>/dev/null | head
        echo "== /vendor/firmware_mnt"; ls /vendor/firmware_mnt 2>/dev/null | head
        echo "== VINTF agm 声明"; grep -c "vendor.qti.hardware.agm" /vendor/etc/vintf/manifest.xml 2>/dev/null
    } > /metadata/neo/audio_state.txt 2>/dev/null
    sync
    sleep 5
done