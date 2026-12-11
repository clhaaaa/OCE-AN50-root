#!/system/bin/sh
M=/debug_ramdisk/magisk
[ -x "$M" ] || { echo "no magisk at $M"; exit 1; }
for u in 2000 0; do
  "$M" --sqlite "INSERT OR REPLACE INTO policies (uid,policy,until,logging,notification) VALUES($u,2,0,1,1)" >/dev/null 2>&1
  echo "grant uid=$u rc=$?"
done
echo "--- policies ---"
"$M" --sqlite "SELECT uid,policy FROM policies" 2>/dev/null
