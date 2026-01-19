#!/bin/bash
echo "======================================"
echo "  HEALTH MONITORING SCRIPT"
echo "======================================"

BACKEND_URL=$(minikube service devops-el-lb --url -n backend)
echo "Backend URL: $BACKEND_URL"
echo ""

error_count=0
for i in {1..3}; do
  echo "Check $i/3..."
  response=$(curl -s -o /dev/null -w '%{http_code}' $BACKEND_URL/api/status)
  echo "  Response: $response"
  if [ "$response" != "200" ]; then
    ((error_count++))
    echo "  Status: FAILED"
  else
    echo "  Status: OK"
  fi
  sleep 5
done

echo ""
echo "Total errors: $error_count/3"

if [ $error_count -gt 1 ]; then
  echo ""
  echo "ROLLBACK TRIGGERED - Switching to BLUE"
  kubectl patch svc devops-el-lb -p '{"spec":{"selector":{"color":"blue"}}}' -n backend
  kubectl scale deployment/devops-el-green --replicas=0 -n backend
  echo "Rollback complete - BLUE is active"
else
  echo ""
  echo "All checks passed - GREEN is healthy"
fi
