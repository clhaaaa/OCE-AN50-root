#!/system/bin/sh
D=/data/local/tmp/magisk-adb
chmod 755 $D/magisk $D/magisk32 $D/magiskboot $D/magiskinit $D/magiskpolicy $D/busybox $D/setup.sh $D/run.sh $D/grant.sh
chmod 755 $D/assets/*.sh 2>/dev/null
echo prep-ok
