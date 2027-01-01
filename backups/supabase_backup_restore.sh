#!/usr/bin/env bash
# ==============================================================================
# أكاديمية لمحة — سكربت النسخ الاحتياطي والاستعادة الكامل لـ Supabase
# ينسخ: جميع الجداول + الدورات + الـ 50 درساً + الاختبارات ومفاتيح الإجابة +
#       تقدم الطلاب + الشهادات + الأطلس + الحالات + إعدادات المنصة + الدوال
# ==============================================================================
set -euo pipefail

MODE="${1:-help}"

if [[ "$MODE" == "backup" ]]; then
  SOURCE_DB_URL="${2:?يرجى تمرير رابط قاعدة البيانات المصدر (Connection String)}"
  OUT_DIR="./backups/snapshot_$(date +%Y%m%d_%H%M%S)"
  mkdir -p "$OUT_DIR"

  echo "1/3 جاري نسخ هيكل قاعدة البيانات (Schema + RPCs + Triggers + RLS)..."
  pg_dump "$SOURCE_DB_URL" \
    --schema=public --schema=private \
    --schema-only --no-owner --no-privileges \
    -f "$OUT_DIR/01_schema.sql"

  echo "2/3 جاري نسخ جميع البيانات (الدورات، الدروس، الاختبارات، التقدم، الشهادات...)..."
  pg_dump "$SOURCE_DB_URL" \
    --schema=public --schema=private \
    --data-only --column-inserts --no-owner --no-privileges \
    -f "$OUT_DIR/02_data.sql"

  echo "3/3 جاري ضغط النسخة الاحتياطية..."
  tar -czf "${OUT_DIR}.tar.gz" -C "$(dirname "$OUT_DIR")" "$(basename "$OUT_DIR")"
  echo "✅ تمت النسخة الاحتياطية الكاملة بنجاح: ${OUT_DIR}.tar.gz"

elif [[ "$MODE" == "restore" ]]; then
  TARGET_DB_URL="${2:?يرجى تمرير رابط قاعدة البيانات الجديدة (Target Connection String)}"
  BACKUP_DIR="${3:?يرجى تمرير مسار مجلد النسخة الاحتياطية (مثلاً ./backups/snapshot_xxxx)}"

  echo "1/2 جاري استعادة الهيكل والجداول والدوال..."
  psql "$TARGET_DB_URL" -v ON_ERROR_STOP=1 -f "$BACKUP_DIR/01_schema.sql"

  echo "2/2 جاري استعادة جميع البيانات..."
  psql "$TARGET_DB_URL" -v ON_ERROR_STOP=1 -f "$BACKUP_DIR/02_data.sql"

  echo "✅ تمت الاستعادة الكاملة إلى قاعدة Supabase الجديدة بنجاح!"

else
  echo "الاستخدام:"
  echo "  لأخذ نسخة احتياطية كاملة:"
  echo "    bash backups/supabase_backup_restore.sh backup \"postgresql://postgres:PASS@db.OLD_REF.supabase.co:5432/postgres\""
  echo ""
  echo "  لاستعادة النسخة إلى قاعدة Supabase جديدة:"
  echo "    bash backups/supabase_backup_restore.sh restore \"postgresql://postgres:PASS@db.NEW_REF.supabase.co:5432/postgres\" ./backups/snapshot_YYYYMMDD_HHMMSS"
fi
