# 🔍 How to Monitor Your Deployment on GCP Console

Here's where to find and monitor each component of your application on the Google Cloud Platform website:

## 🌐 Access GCP Console

1. **Go to:** https://console.cloud.google.com
2. **Select Project:** `gitmesh-475518`

---

## 1️⃣ Frontend & Backend (Cloud Run)

### **Navigation:**
```
☰ Menu → Cloud Run
```

**Direct Link:** https://console.cloud.google.com/run?project=gitmesh-475518

### **What You'll See:**

| Service Name | Type | URL |
|-------------|------|-----|
| `flagright-frontend` | Frontend | https://flagright-frontend-diw4l5t5lq-uc.a.run.app |
| `flagright-backend` | Backend API | https://flagright-backend-diw4l5t5lq-uc.a.run.app |

### **Features Available:**

**For Each Service, Click to See:**
- **📊 Metrics Tab:**
  - Request count
  - Request latency
  - Container instances
  - CPU & Memory usage
  - Error rates

- **📝 Logs Tab:**
  - Real-time application logs
  - Error messages
  - Startup logs (including "Database populated successfully!")
  - Request/response logs

- **⚙️ Details Tab:**
  - Container image
  - Environment variables
  - CPU/Memory allocation
  - Min/Max instances
  - Timeout settings

- **🔄 Revisions Tab:**
  - Deployment history
  - Rollback options
  - Traffic splitting

---

## 2️⃣ Neo4j Database (Compute Engine VM)

### **Navigation:**
```
☰ Menu → Compute Engine → VM instances
```

**Direct Link:** https://console.cloud.google.com/compute/instances?project=gitmesh-475518

### **What You'll See:**

| VM Name | Zone | External IP | Status |
|---------|------|-------------|--------|
| `flagright-neo4j-vm` | us-central1-a | 34.67.218.29 | Running ✅ |

### **Features Available:**

**Click on VM Name to See:**
- **📊 Monitoring Tab:**
  - CPU utilization
  - Disk I/O
  - Network traffic
  - Memory usage (if monitoring agent installed)

- **📝 Logs Tab:**
  - Serial port output
  - System logs
  - Docker container logs

- **⚙️ Details Tab:**
  - Machine type (e2-medium)
  - Boot disk (20GB)
  - Network interfaces
  - Firewall rules

- **🔌 SSH Access:**
  - Click "SSH" button to connect directly
  - Run: `sudo docker logs neo4j` to see Neo4j logs

---

## 3️⃣ Container Images (Container Registry)

### **Navigation:**
```
☰ Menu → Container Registry
```

**Direct Link:** https://console.cloud.google.com/gcr/images/gitmesh-475518?project=gitmesh-475518

### **What You'll See:**

| Image Name | Tags | Size |
|------------|------|------|
| `flagright-frontend` | latest | ~50MB |
| `flagright-backend` | latest | ~150MB |

**Features:**
- View all image versions
- See build history
- Delete old images to save storage costs

---

## 4️⃣ Build History (Cloud Build)

### **Navigation:**
```
☰ Menu → Cloud Build → History
```

**Direct Link:** https://console.cloud.google.com/cloud-build/builds?project=gitmesh-475518

### **What You'll See:**
- All build jobs (frontend, backend, neo4j)
- Build status (Success/Failed)
- Build duration
- Detailed build logs
- Trigger information

---

## 5️⃣ Logs Explorer (Centralized Logging)

### **Navigation:**
```
☰ Menu → Logging → Logs Explorer
```

**Direct Link:** https://console.cloud.google.com/logs?project=gitmesh-475518

### **Useful Queries:**

**Frontend Logs:**
```
resource.type="cloud_run_revision"
resource.labels.service_name="flagright-frontend"
```

**Backend Logs:**
```
resource.type="cloud_run_revision"
resource.labels.service_name="flagright-backend"
```

**Neo4j VM Logs:**
```
resource.type="gce_instance"
resource.labels.instance_id="flagright-neo4j-vm"
```

**Search for Errors:**
```
severity>=ERROR
```

---

## 6️⃣ Monitoring Dashboard (Metrics)

### **Navigation:**
```
☰ Menu → Monitoring → Dashboards
```

**Direct Link:** https://console.cloud.google.com/monitoring?project=gitmesh-475518

### **Create Custom Dashboard:**
1. Click "Create Dashboard"
2. Add widgets for:
   - Cloud Run request count
   - Cloud Run latency
   - VM CPU usage
   - VM disk usage

---

## 7️⃣ Networking (Firewall Rules)

### **Navigation:**
```
☰ Menu → VPC Network → Firewall
```

**Direct Link:** https://console.cloud.google.com/networking/firewalls/list?project=gitmesh-475518

### **Your Firewall Rules:**

| Rule Name | Ports | Purpose |
|-----------|-------|---------|
| `allow-neo4j-bolt` | 7687 | Neo4j Bolt protocol |
| `allow-neo4j-http` | 7474 | Neo4j Browser UI |

---

## 8️⃣ Billing & Cost

### **Navigation:**
```
☰ Menu → Billing → Reports
```

**Direct Link:** https://console.cloud.google.com/billing?project=gitmesh-475518

### **What You'll See:**
- Daily/Monthly costs
- Cost breakdown by service:
  - Cloud Run
  - Compute Engine
  - Container Registry
  - Cloud Build
  - Network egress

---

## 🎯 Quick Access Checklist

**To Monitor Your App:**

1. **Check if services are running:**
   - Cloud Run → See both services "Running" ✅

2. **View application logs:**
   - Cloud Run → Click service → Logs tab

3. **Check Neo4j database:**
   - Compute Engine → VM instances → flagright-neo4j-vm
   - Or SSH: `sudo docker ps` to see Neo4j container

4. **Monitor performance:**
   - Cloud Run → Click service → Metrics tab

5. **View costs:**
   - Billing → Reports

---

## 📱 Mobile App (Optional)

You can also monitor from your phone:
- Download "Google Cloud Console" app (iOS/Android)
- Login with your Google account
- Select project `gitmesh-475518`
- View services, logs, and metrics on the go

---

## 🔔 Set Up Alerts (Recommended)

**Navigation:** `☰ Menu → Monitoring → Alerting`

**Create alerts for:**
- Cloud Run service down
- High error rate (>5%)
- VM CPU usage >80%
- High response latency (>1s)

This way you'll get email/SMS notifications if something goes wrong!

---

**Most Important Links for You:**

1. **Cloud Run Services:** https://console.cloud.google.com/run?project=gitmesh-475518
2. **VM Instances:** https://console.cloud.google.com/compute/instances?project=gitmesh-475518
3. **Logs Explorer:** https://console.cloud.google.com/logs?project=gitmesh-475518

Bookmark these for quick access! 🔖