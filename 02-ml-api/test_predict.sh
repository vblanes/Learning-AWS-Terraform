#!/usr/bin/env bash
set -euo pipefail

BASE_URL="${1:-http://127.0.0.1:8000}"

echo "1. Checking /health at ${BASE_URL}..."
curl -sS -f "${BASE_URL}/health"
echo -e "\n"

echo "2. Sending POST /predict..."
curl -sS -f -X POST "${BASE_URL}/predict" \
  -H "Content-Type: application/json" \
  -d '{
        "age": 22,
        "gender_encoded": 1,
        "disability_flag": 0,
        "international_student": 0,
        "first_generation": 0,
        "socioeconomic_deprivation_index": 5.0,
        "admission_grade": 72.0,
        "prior_qualification_grade": 70.0,
        "study_load": 12.0,
        "study_hours_per_week": 22.5,
        "gpa_score_avg": 65.0,
        "gpa_score_trend": 0.0,
        "pass_rate": 0.7692,
        "first_assessment_score": 65.0,
        "attendance_rate": 73.1,
        "lms_engagement_score": 42.0,
        "lms_active_days_ratio": 0.4,
        "engagement_trend": 0.0,
        "longest_inactivity_gap_days": 12,
        "submission_lateness_days": 0.0,
        "missed_submissions_count": 0,
        "stress_level_scale": 5.0,
        "anxiety_score": 6.0,
        "depression_score": 5.4,
        "burnout_score": 5.0,
        "sleep_hours_per_day": 6.8,
        "social_support_score": 6.0,
        "academic_pressure_score": 6.0,
        "extracurricular_participation": 0
      }'
echo ""
