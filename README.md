# Student Attendance System — Web App (Vercel/Netlify Deploy)

Next.js web application for Student Attendance System.

## Setup
```bash
npm install
cp .env.example .env
npx prisma db push
npm run dev
```

## Environment Variables (for Vercel/Netlify)
Set DATABASE_URL to your Supabase PostgreSQL connection string:
```
postgresql://postgres:YOUR_PASSWORD@db.srwlihhvipuorndnjbgk.supabase.co:5432/postgres
```

After deploy, visit /api/setup to seed the database (creates admin + students + subjects).

## Demo
- Admin: admin / admin123
- Student: CSE21001 / student123

## Supabase Project
- Project ref: srwlihhvipuorndnjbgk
- Go to https://supabase.com/dashboard/project/srwlihhvipuorndnjbgk
- Run schema.sql in SQL Editor to create tables
- Run seed.sql to insert demo data
