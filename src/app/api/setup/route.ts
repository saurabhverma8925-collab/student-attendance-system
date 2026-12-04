import { NextRequest, NextResponse } from 'next/server'
import { db } from '@/lib/db'
import { hashPassword } from '@/lib/auth'

// GET /api/setup — creates tables + seeds demo data
// Call this ONCE after deploying to Vercel with DATABASE_URL set to Supabase
export async function GET() {
  try {
    // Check if admin already exists
    const adminCount = await db.admin.count()
    if (adminCount > 0) {
      return NextResponse.json({
        ok: true,
        message: 'Database already set up. Login with admin/admin123',
        adminCount,
        studentCount: await db.student.count(),
        subjectCount: await db.subject.count(),
      })
    }

    // Create admin
    const admin = await db.admin.create({
      data: {
        username: 'admin',
        passwordHash: hashPassword('admin123'),
        name: 'System Administrator',
        role: 'admin',
      },
    })

    // Create 10 students
    const students = [
      { studentId: 'CSE21001', name: 'Aarav Sharma', branch: 'CSE', section: 'A', semester: 3, email: 'aarav@college.edu', phone: '9876543210' },
      { studentId: 'CSE21002', name: 'Diya Patel', branch: 'CSE', section: 'A', semester: 3, email: 'diya@college.edu', phone: '9876543211' },
      { studentId: 'CSE21003', name: 'Vivaan Gupta', branch: 'CSE', section: 'A', semester: 3, email: 'vivaan@college.edu', phone: '9876543212' },
      { studentId: 'CSE21004', name: 'Ananya Reddy', branch: 'CSE', section: 'B', semester: 3, email: 'ananya@college.edu', phone: '9876543213' },
      { studentId: 'CSE21005', name: 'Aditya Nair', branch: 'CSE', section: 'B', semester: 3, email: 'aditya@college.edu', phone: '9876543214' },
      { studentId: 'CSE21006', name: 'Ishaan Verma', branch: 'CSE', section: 'B', semester: 3, email: 'ishaan@college.edu', phone: '9876543215' },
      { studentId: 'CSE21007', name: 'Saanvi Iyer', branch: 'CSE', section: 'A', semester: 3, email: 'saanvi@college.edu', phone: '9876543216' },
      { studentId: 'CSE21008', name: 'Arjun Mehta', branch: 'CSE', section: 'A', semester: 3, email: 'arjun@college.edu', phone: '9876543217' },
      { studentId: 'ECE21001', name: 'Kavya Singh', branch: 'ECE', section: 'A', semester: 3, email: 'kavya@college.edu', phone: '9876543218' },
      { studentId: 'ECE21002', name: 'Rohan Das', branch: 'ECE', section: 'A', semester: 3, email: 'rohan@college.edu', phone: '9876543219' },
    ]

    for (const s of students) {
      await db.student.create({
        data: {
          ...s,
          passwordHash: hashPassword('student123'),
          passwordPlain: 'student123',
        },
      })
    }

    // Create subjects
    const subjects = [
      { code: 'CS301', name: 'Data Structures & Algorithms', branch: 'CSE', semester: 3 },
      { code: 'CS302', name: 'Operating Systems', branch: 'CSE', semester: 3 },
      { code: 'CS303', name: 'Database Management Systems', branch: 'CSE', semester: 3 },
      { code: 'CS304', name: 'Computer Networks', branch: 'CSE', semester: 3 },
      { code: 'MA301', name: 'Engineering Mathematics III', branch: 'CSE', semester: 3 },
      { code: 'EC301', name: 'Digital Electronics', branch: 'ECE', semester: 3 },
    ]

    for (const sub of subjects) {
      await db.subject.create({ data: { ...sub, totalClasses: 0 } })
    }

    return NextResponse.json({
      ok: true,
      message: 'Database setup complete! You can now login.',
      created: { admin: 1, students: students.length, subjects: subjects.length },
      credentials: {
        admin: 'admin / admin123',
        student: 'CSE21001 / student123',
      },
    })
  } catch (e: any) {
    return NextResponse.json({
      error: 'Setup failed',
      message: e.message,
      hint: 'Make sure DATABASE_URL is set in Vercel Environment Variables to your Supabase PostgreSQL connection string. Format: postgresql://postgres:YOUR_PASSWORD@db.dafvnspqfeoaudbyzuju.supabase.co:5432/postgres',
    }, { status: 500 })
  }
}
