#!/system/bin/sh
D=/data/local/tmp/magisk-adb
rm -f $D/up.log
/system/bin/sh $D/setup.sh up > $D/up.log 2>&1
echo "RC=$?"
echo "===== up.log ====="
cat $D/up.log
