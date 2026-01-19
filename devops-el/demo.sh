#!/bin/bash

#######################################################################
#                    BLUE-GREEN DEPLOYMENT DEMO                       #
#                                                                     #
#  This script demonstrates the Blue-Green deployment strategy        #
#  with automatic health monitoring and rollback capabilities.        #
#######################################################################

set -e

clear
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

# Setup Minikube Docker environment
eval $(minikube docker-env) 2>/dev/null

BACKEND_URL=$(minikube service devops-el-lb -n backend --url 2>/dev/null)

print_header() {
    echo ""
    echo "======================================================================"
    echo "  $1"
    echo "======================================================================"
    echo ""
}

print_stage() {
    echo ""
    echo "----------------------------------------------------------------------"
    echo "  STAGE: $1"
    echo "----------------------------------------------------------------------"
}

print_info() {
    echo "  [INFO] $1"
}

print_result() {
    echo "  [RESULT] $1"
}

wait_for_user() {
    echo ""
    read -p "  Press ENTER to proceed to the next stage..."
    echo ""
}

#######################################################################
print_header "BLUE-GREEN DEPLOYMENT DEMONSTRATION"

echo "  Blue-Green Deployment is a release strategy that maintains two"
echo "  identical production environments - BLUE (current) and GREEN (new)."
echo ""
echo "  Benefits:"
echo "    - Zero downtime during deployments"
echo "    - Instant rollback capability"
echo "    - Safe testing in production-like environment"
echo ""
echo "  Backend URL: $BACKEND_URL"

wait_for_user

#######################################################################
print_stage "1/6 - INITIAL STATE (BLUE ENVIRONMENT ACTIVE)"

print_info "Currently, all traffic is routed to the BLUE environment (v1)."
print_info "The GREEN environment is idle with 0 replicas."
echo ""

print_info "Checking current service selector:"
current_color=$(kubectl get svc devops-el-lb -n backend -o jsonpath='{.spec.selector.color}')
print_result "Service selector: color=$current_color"
echo ""

print_info "Checking deployment replicas:"
blue_replicas=$(kubectl get deployment devops-el-blue -n backend -o jsonpath='{.spec.replicas}')
green_replicas=$(kubectl get deployment devops-el-green -n backend -o jsonpath='{.spec.replicas}')
print_result "Blue replicas: $blue_replicas (active)"
print_result "Green replicas: $green_replicas (idle)"
echo ""

print_info "Testing BLUE environment endpoints:"
echo ""
echo "  GET / (Root endpoint):"
echo "    Response: $(curl -s $BACKEND_URL/)"
echo ""
echo "  GET /health (Health check):"
echo "    Response: $(curl -s $BACKEND_URL/health)"
echo ""
echo "  GET /api/status (API status):"
response=$(curl -s -w " [HTTP %{http_code}]" $BACKEND_URL/api/status)
echo "    Response: $response"

wait_for_user

#######################################################################
print_stage "2/6 - DEPLOY NEW VERSION TO GREEN ENVIRONMENT"

print_info "Deploying v2 (buggy version) to the GREEN environment."
print_info "Note: v2 intentionally has a bug in /api/status to demonstrate rollback."
echo ""

print_info "Updating GREEN deployment with v2 image..."
kubectl set image deployment/devops-el-green devops-el=devops-el:v2 -n backend
print_result "Image updated to devops-el:v2"
echo ""

print_info "Scaling GREEN deployment to 1 replica..."
kubectl scale deployment/devops-el-green --replicas=1 -n backend
print_result "Scale command executed"
echo ""

print_info "Waiting for GREEN deployment to be ready..."
kubectl rollout status deployment/devops-el-green -n backend --timeout=60s
print_result "GREEN deployment is ready"
echo ""

print_info "Current state after deployment:"
blue_replicas=$(kubectl get deployment devops-el-blue -n backend -o jsonpath='{.spec.replicas}')
green_replicas=$(kubectl get deployment devops-el-green -n backend -o jsonpath='{.spec.replicas}')
print_result "Blue replicas: $blue_replicas"
print_result "Green replicas: $green_replicas"
print_result "Traffic still going to: BLUE (service selector unchanged)"

wait_for_user

#######################################################################
print_stage "3/6 - SWITCH TRAFFIC FROM BLUE TO GREEN"

print_info "This is the key step in Blue-Green deployment."
print_info "We will update the Kubernetes Service selector to route traffic to GREEN."
echo ""

print_info "Current service selector:"
current_color=$(kubectl get svc devops-el-lb -n backend -o jsonpath='{.spec.selector.color}')
print_result "color=$current_color"
echo ""

print_info "Executing traffic switch command:"
echo "    kubectl patch svc devops-el-lb -n backend -p '{\"spec\":{\"selector\":{\"color\":\"green\"}}}'"
echo ""
kubectl patch svc devops-el-lb -n backend -p '{"spec":{"selector":{"color":"green"}}}'
echo ""

print_info "New service selector:"
new_color=$(kubectl get svc devops-el-lb -n backend -o jsonpath='{.spec.selector.color}')
print_result "color=$new_color"
echo ""

print_result "TRAFFIC SWITCH COMPLETE - All requests now go to GREEN (v2)"

wait_for_user

#######################################################################
print_stage "4/6 - VERIFY GREEN ENVIRONMENT"

print_info "Testing the GREEN environment endpoints:"
print_info "The /api/status endpoint will return an error (intentional bug in v2)."
echo ""

sleep 2

echo "  GET / (Root endpoint):"
echo "    Response: $(curl -s $BACKEND_URL/)"
echo ""
echo "  GET /health (Health check):"
echo "    Response: $(curl -s $BACKEND_URL/health)"
echo ""
echo "  GET /api/status (API status - WILL FAIL):"
response=$(curl -s $BACKEND_URL/api/status)
http_code=$(curl -s -o /dev/null -w '%{http_code}' $BACKEND_URL/api/status)
echo "    Response: $response"
echo "    HTTP Code: $http_code (Expected: 200, Actual: $http_code - ERROR)"
echo ""

print_result "The bug in v2 has been detected - API returns HTTP $http_code instead of 200"

wait_for_user

#######################################################################
print_stage "5/6 - HEALTH MONITORING AND AUTOMATIC ROLLBACK"

print_info "Running automated health checks (3 checks with 3-second intervals)."
print_info "Rollback will be triggered if more than 1 check fails."
echo ""

error_count=0
for i in 1 2 3; do
    echo "  Health Check $i/3:"
    response=$(curl -s -o /dev/null -w '%{http_code}' $BACKEND_URL/api/status)
    if [ "$response" != "200" ]; then
        ((error_count++))
        echo "    Status: FAILED (HTTP $response)"
        echo "    Error count: $error_count"
    else
        echo "    Status: PASSED (HTTP 200)"
    fi
    if [ $i -lt 3 ]; then
        sleep 3
    fi
done

echo ""
echo "  ------------------------------"
echo "  Health Check Summary"
echo "  ------------------------------"
echo "  Total checks: 3"
echo "  Failed checks: $error_count"
echo "  Threshold: >1 failure triggers rollback"
echo ""

if [ $error_count -gt 1 ]; then
    print_result "FAILURE THRESHOLD EXCEEDED - Initiating automatic rollback"
    echo ""
    
    print_info "Switching traffic back to BLUE..."
    kubectl patch svc devops-el-lb -n backend -p '{"spec":{"selector":{"color":"blue"}}}'
    print_result "Service selector updated to color=blue"
    echo ""
    
    print_info "Scaling down GREEN deployment..."
    kubectl scale deployment/devops-el-green --replicas=0 -n backend
    print_result "GREEN scaled to 0 replicas"
    echo ""
    
    print_result "ROLLBACK COMPLETE - Traffic restored to BLUE (v1)"
else
    print_result "All checks passed - GREEN deployment is healthy"
fi

wait_for_user

#######################################################################
print_stage "6/6 - FINAL STATE VERIFICATION"

print_info "Verifying the system state after rollback:"
echo ""

current_color=$(kubectl get svc devops-el-lb -n backend -o jsonpath='{.spec.selector.color}')
blue_replicas=$(kubectl get deployment devops-el-blue -n backend -o jsonpath='{.spec.replicas}')
green_replicas=$(kubectl get deployment devops-el-green -n backend -o jsonpath='{.spec.replicas}')

echo "  Service Configuration:"
echo "    Active environment: $(echo $current_color | tr '[:lower:]' '[:upper:]')"
echo ""
echo "  Deployment Status:"
echo "    Blue replicas: $blue_replicas"
echo "    Green replicas: $green_replicas"
echo ""

print_info "Testing final endpoint responses:"
echo ""
echo "  GET / (Root endpoint):"
echo "    Response: $(curl -s $BACKEND_URL/)"
echo ""
echo "  GET /api/status (API status):"
response=$(curl -s -w " [HTTP %{http_code}]" $BACKEND_URL/api/status)
echo "    Response: $response"

#######################################################################
print_header "DEMONSTRATION COMPLETE"

echo "  Summary:"
echo "    1. Started with BLUE (v1) serving all traffic"
echo "    2. Deployed v2 (buggy) to GREEN environment"
echo "    3. Switched traffic to GREEN"
echo "    4. Health monitoring detected failures in v2"
echo "    5. Automatic rollback restored traffic to BLUE"
echo "    6. System recovered with zero downtime"
echo ""
echo "  Key Takeaway:"
echo "    Blue-Green deployment enables safe releases with instant rollback,"
echo "    ensuring service continuity even when bugs reach production."
echo ""
echo "======================================================================"
