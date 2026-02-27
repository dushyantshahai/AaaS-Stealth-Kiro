# Phase 1 Testing Guide

Complete guide to test all Phase 1 features.

## Prerequisites

Before testing, ensure:
- ✅ PostgreSQL is running
- ✅ Database `aaas_platform` exists
- ✅ Environment variables are configured in `.env`
- ✅ Dependencies are installed (`npm install`)

## Step 1: Database Setup

```bash
# Create database (if not already created)
createdb aaas_platform

# Run migrations
cd apps/backend
npm run migrate
```

Expected output:
```
🔄 Starting database migrations...
Running migration: 001_create_institutes_and_users.sql
✅ 001_create_institutes_and_users.sql completed successfully
✅ All migrations completed successfully!
```

## Step 2: Start Development Servers

### Option A: Start Both Servers (Recommended)
```bash
# From root directory
npm run dev
```

This starts:
- Backend on http://localhost:4000
- Frontend on http://localhost:3000

### Option B: Start Separately
```bash
# Terminal 1: Backend
cd apps/backend
npm run dev

# Terminal 2: Frontend
cd apps/frontend
npm run dev
```

Wait for both servers to start. You should see:
- Backend: `🚀 AaaS Backend Server running on http://localhost:4000`
- Frontend: `✓ Ready in [time]ms`

## Step 3: Test Backend API (Optional)

### Automated API Testing
```bash
# Make script executable (Linux/Mac)
chmod +x scripts/test-phase-1.sh

# Run tests
./scripts/test-phase-1.sh
```

### Manual API Testing with curl

```bash
# 1. Health check
curl http://localhost:4000/health

# 2. Register institute
curl -X POST http://localhost:4000/api/v1/auth/register/institute \
  -H "Content-Type: application/json" \
  -d '{
    "instituteName": "Commerce Academy",
    "instituteCode": "CA001",
    "adminEmail": "admin@commerce.edu",
    "adminFullName": "Admin User",
    "adminPassword": "demo123"
  }'

# Save the token from the response

# 3. Create professor
curl -X POST http://localhost:4000/api/v1/admins/professors \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer YOUR_TOKEN_HERE" \
  -d '{
    "email": "prof@commerce.edu",
    "fullName": "Professor Name",
    "password": "demo123"
  }'
```

## Step 4: Test Frontend UI

### 4.1 Institute Registration

1. Open browser to http://localhost:3000
2. Click **"Register Institute"**
3. Fill in the form:
   - Institute Name: `Commerce Academy`
   - Institute Code: `CA001`
   - Admin Full Name: `Your Name`
   - Admin Email: `admin@commerce.edu`
   - Password: `demo123`
   - Confirm Password: `demo123`
4. Click **"Register Institute"**

✅ **Expected Result**:
- Redirected to `/admin/professors`
- Sidebar shows "Professors", "Students", "Analytics"
- Header shows your name and logout button

### 4.2 Create Professors

1. On the Professors page, click **"Add Professor"**
2. Fill in the form:
   - Full Name: `Prof. Rajesh Kumar`
   - Email: `prof1@commerce.edu`
   - Password: `demo123`
3. Click **"Create Professor"**
4. Repeat to create 2-3 more professors

✅ **Expected Result**:
- Professor appears in the table
- Form closes automatically
- Table shows: Name, Email, Created At, Actions

### 4.3 Create Students (Individual)

1. Navigate to **"Students"** page via sidebar
2. Click **"Add Student"**
3. Fill in the form:
   - Full Name: `Rahul Sharma`
   - Email: `student1@commerce.edu`
   - Roll Number: `2024001` (optional)
   - Password: `demo123`
4. Click **"Create Student"**

✅ **Expected Result**: Student appears in table

### 4.4 Bulk Upload Students (CSV)

1. On the Students page, click **"Upload CSV"**
2. Select the file: `scripts/test-data/sample-students.csv`
3. Wait for upload to complete

✅ **Expected Result**:
- Upload results card appears
- Shows "Successfully created: 10"
- All 10 students appear in table
- Table shows: Name, Email, Roll Number, Created At, Actions

### 4.5 Delete User

1. Click **"Delete"** button on any professor or student
2. Confirm the deletion prompt

✅ **Expected Result**:
- Entry removed from table
- Count updates

### 4.6 Test Login with Different Roles

1. Click **"Logout"** in header
2. Go to http://localhost:3000/login
3. Test each role:

**Admin Login:**
- Role: Admin
- Email: `admin@commerce.edu`
- Password: `demo123`
- ✅ Should redirect to `/admin/professors`

**Professor Login:**
- Role: Professor
- Email: `prof1@commerce.edu`
- Password: `demo123`
- ✅ Should redirect to `/professor/dashboard` (placeholder for Phase 2)

**Student Login:**
- Role: Student
- Email: `student1@commerce.edu`
- Password: `demo123`
- ✅ Should redirect to `/student/dashboard` (placeholder for Phase 6)

### 4.7 Test Authentication Protection

1. While logged out, try to access:
   - http://localhost:3000/admin/professors
   - ✅ Should redirect to `/login`

2. Login as professor, then try to access:
   - http://localhost:3000/admin/professors
   - ✅ Should redirect to `/login` (role mismatch)

## Step 5: Test Error Cases

### Invalid Login
- Email: `wrong@example.com`
- Password: `wrongpassword`
- ✅ Should show error message

### Duplicate Email
- Try creating professor with email that already exists
- ✅ Should show error: "Email already exists"

### Invalid Institute Code
- Try registering with existing institute code
- ✅ Should show error: "Institute code already exists"

### Missing Required Fields
- Try submitting forms with empty fields
- ✅ Should show validation errors

## Step 6: Verify Database

Connect to PostgreSQL and verify data:

```sql
-- Connect to database
psql aaas_platform

-- Check institutes
SELECT * FROM institutes;

-- Check admins
SELECT id, email, full_name, created_at FROM admins;

-- Check professors
SELECT id, email, full_name, created_at FROM professors;

-- Check students
SELECT id, email, full_name, roll_number FROM students;

-- Verify password hashing (should NOT show plain text)
SELECT email, password_hash FROM students LIMIT 1;
```

✅ **Expected Result**:
- All tables have data
- Passwords are hashed (bcrypt format: `$2b$10$...`)
- Foreign keys are correct (institute_id matches)
- Timestamps are set

## Common Issues & Solutions

### Issue: "ECONNREFUSED" error
**Solution**: Backend is not running. Start with `npm run dev` from root.

### Issue: "Cannot find module" error
**Solution**: Install dependencies with `npm install` from root.

### Issue: Database connection error
**Solution**:
1. Check PostgreSQL is running: `pg_isready`
2. Verify DATABASE_URL in `.env`
3. Ensure database exists: `psql -l | grep aaas_platform`

### Issue: Migration already applied error
**Solution**: Drop and recreate database:
```bash
dropdb aaas_platform
createdb aaas_platform
cd apps/backend && npm run migrate
```

### Issue: "Token expired" or "Invalid token"
**Solution**: Logout and login again. Tokens expire after 7 days.

### Issue: CSV upload fails
**Solution**:
1. Check CSV format matches: `email,fullName,rollNumber,password`
2. No BOM (byte order mark) in file
3. Use LF line endings (not CRLF)

### Issue: Frontend shows 404 on refresh
**Solution**: This is expected for Next.js dev server. Use the navigation or go back to home.

## Test Checklist

Use this checklist to verify all features:

- [ ] Backend health check responds
- [ ] Database migrations run successfully
- [ ] Institute registration works
- [ ] Admin login works
- [ ] Create professor works
- [ ] List professors works
- [ ] Delete professor works
- [ ] Create student works
- [ ] CSV bulk upload works (10 students)
- [ ] List students works
- [ ] Delete student works
- [ ] Professor login works
- [ ] Student login works
- [ ] Logout works
- [ ] Protected routes redirect to login
- [ ] Role-based access control works
- [ ] Error messages display correctly
- [ ] Passwords are hashed in database
- [ ] Table data displays correctly

## Performance Checks

- [ ] Page loads in <2 seconds
- [ ] API responses in <500ms
- [ ] No console errors in browser
- [ ] No errors in terminal logs
- [ ] Mobile responsive (test on small screen)

## Security Checks

- [ ] Passwords are not visible in network requests
- [ ] JWT token is stored (check localStorage)
- [ ] Cannot access admin routes as professor
- [ ] Cannot access admin routes as student
- [ ] Cannot perform actions without authentication

---

## Next Steps After Testing

If all tests pass:
✅ **Phase 1 is complete and working!**

Proceed to **Phase 2: Content Library & Curriculum Model**

If tests fail:
- Review error messages
- Check terminal logs for backend errors
- Check browser console for frontend errors
- Refer to Common Issues section above
- Ask for help with specific error details

---

**Happy Testing!** 🧪
