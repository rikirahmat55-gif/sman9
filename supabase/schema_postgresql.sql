CREATE EXTENSION IF NOT EXISTS "pgcrypto";

CREATE OR REPLACE FUNCTION set_updated_at()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- 1..31 Tabel Standar
CREATE TABLE schools (id UUID PRIMARY KEY DEFAULT gen_random_uuid(), slug TEXT UNIQUE NOT NULL, name TEXT NOT NULL, level TEXT NOT NULL, npsn TEXT, accreditation TEXT, email TEXT, phone TEXT, address TEXT, primary_color TEXT DEFAULT '#1d4ed8', accent_color TEXT DEFAULT '#38bdf8', dark_color TEXT DEFAULT '#0f172a', created_at TIMESTAMPTZ DEFAULT NOW(), updated_at TIMESTAMPTZ DEFAULT NOW());
CREATE TABLE roles (id BIGSERIAL PRIMARY KEY, name TEXT UNIQUE NOT NULL);
CREATE TABLE permissions (id BIGSERIAL PRIMARY KEY, code TEXT UNIQUE NOT NULL);
CREATE TABLE role_permissions (role_id BIGINT REFERENCES roles(id) ON DELETE CASCADE, permission_id BIGINT REFERENCES permissions(id) ON DELETE CASCADE, PRIMARY KEY (role_id, permission_id));
CREATE TABLE users (id UUID PRIMARY KEY DEFAULT gen_random_uuid(), school_id UUID REFERENCES schools(id) ON DELETE CASCADE, auth_user_id UUID, email TEXT NOT NULL, full_name TEXT NOT NULL, role_id BIGINT REFERENCES roles(id), is_active BOOLEAN DEFAULT TRUE, created_at TIMESTAMPTZ DEFAULT NOW(), updated_at TIMESTAMPTZ DEFAULT NOW());
CREATE TABLE login_attempts (id BIGSERIAL PRIMARY KEY, school_id UUID REFERENCES schools(id), email TEXT NOT NULL, ip_address TEXT, attempts INT DEFAULT 1, locked_until TIMESTAMPTZ, updated_at TIMESTAMPTZ DEFAULT NOW());
CREATE TABLE settings (id BIGSERIAL PRIMARY KEY, school_id UUID REFERENCES schools(id) ON DELETE CASCADE, key TEXT NOT NULL, value TEXT, updated_at TIMESTAMPTZ DEFAULT NOW());
CREATE TABLE school_profiles (id BIGSERIAL PRIMARY KEY, school_id UUID REFERENCES schools(id) ON DELETE CASCADE, principal_name TEXT, welcome_text TEXT, history TEXT, vision TEXT, mission TEXT, org_structure TEXT, updated_at TIMESTAMPTZ DEFAULT NOW());
CREATE TABLE teachers (id BIGSERIAL PRIMARY KEY, school_id UUID REFERENCES schools(id) ON DELETE CASCADE, nip TEXT, nuptk TEXT, name TEXT NOT NULL, subject TEXT, updated_at TIMESTAMPTZ DEFAULT NOW());
CREATE TABLE staff (id BIGSERIAL PRIMARY KEY, school_id UUID REFERENCES schools(id) ON DELETE CASCADE, nip TEXT, name TEXT NOT NULL, position TEXT, updated_at TIMESTAMPTZ DEFAULT NOW());
CREATE TABLE classes (id BIGSERIAL PRIMARY KEY, school_id UUID REFERENCES schools(id) ON DELETE CASCADE, name TEXT NOT NULL, homeroom_teacher TEXT, student_count INT DEFAULT 0, updated_at TIMESTAMPTZ DEFAULT NOW());
CREATE TABLE students (id BIGSERIAL PRIMARY KEY, school_id UUID REFERENCES schools(id) ON DELETE CASCADE, nisn TEXT UNIQUE, name TEXT NOT NULL, class_id BIGINT REFERENCES classes(id) ON DELETE SET NULL, gender TEXT, updated_at TIMESTAMPTZ DEFAULT NOW());
CREATE TABLE news_categories (id BIGSERIAL PRIMARY KEY, school_id UUID REFERENCES schools(id) ON DELETE CASCADE, name TEXT NOT NULL, slug TEXT NOT NULL);
CREATE TABLE news (id BIGSERIAL PRIMARY KEY, school_id UUID REFERENCES schools(id) ON DELETE CASCADE, category_id BIGINT REFERENCES news_categories(id) ON DELETE SET NULL, title TEXT NOT NULL, slug TEXT NOT NULL, body TEXT, status TEXT DEFAULT 'draft', published_at TIMESTAMPTZ, created_at TIMESTAMPTZ DEFAULT NOW(), updated_at TIMESTAMPTZ DEFAULT NOW());
CREATE TABLE announcements (id BIGSERIAL PRIMARY KEY, school_id UUID REFERENCES schools(id) ON DELETE CASCADE, title TEXT NOT NULL, body TEXT, is_active BOOLEAN DEFAULT TRUE, updated_at TIMESTAMPTZ DEFAULT NOW());
CREATE TABLE pages (id BIGSERIAL PRIMARY KEY, school_id UUID REFERENCES schools(id) ON DELETE CASCADE, slug TEXT NOT NULL, title TEXT NOT NULL, content TEXT, updated_at TIMESTAMPTZ DEFAULT NOW());
CREATE TABLE menus (id BIGSERIAL PRIMARY KEY, school_id UUID REFERENCES schools(id) ON DELETE CASCADE, parent_id BIGINT REFERENCES menus(id) ON DELETE SET NULL, title TEXT NOT NULL, url TEXT NOT NULL, sort_order INT DEFAULT 0);
CREATE TABLE sliders (id BIGSERIAL PRIMARY KEY, school_id UUID REFERENCES schools(id) ON DELETE CASCADE, title TEXT, image_url TEXT, sort_order INT DEFAULT 0);
CREATE TABLE agendas (id BIGSERIAL PRIMARY KEY, school_id UUID REFERENCES schools(id) ON DELETE CASCADE, title TEXT NOT NULL, event_date DATE, location TEXT);
CREATE TABLE achievements (id BIGSERIAL PRIMARY KEY, school_id UUID REFERENCES schools(id) ON DELETE CASCADE, title TEXT NOT NULL, level TEXT, year INT, holder_name TEXT);
CREATE TABLE extracurriculars (id BIGSERIAL PRIMARY KEY, school_id UUID REFERENCES schools(id) ON DELETE CASCADE, name TEXT NOT NULL, schedule TEXT);
CREATE TABLE facilities (id BIGSERIAL PRIMARY KEY, school_id UUID REFERENCES schools(id) ON DELETE CASCADE, name TEXT NOT NULL, quantity INT DEFAULT 1, condition_status TEXT DEFAULT 'Baik');
CREATE TABLE galleries (id BIGSERIAL PRIMARY KEY, school_id UUID REFERENCES schools(id) ON DELETE CASCADE, title TEXT NOT NULL, youtube_url TEXT);
CREATE TABLE gallery_images (id BIGSERIAL PRIMARY KEY, school_id UUID REFERENCES schools(id) ON DELETE CASCADE, gallery_id BIGINT REFERENCES galleries(id) ON DELETE CASCADE, image_url TEXT NOT NULL, thumb_url TEXT);
CREATE TABLE documents (id BIGSERIAL PRIMARY KEY, school_id UUID REFERENCES schools(id) ON DELETE CASCADE, title TEXT NOT NULL, file_url TEXT NOT NULL, download_count INT DEFAULT 0);
CREATE TABLE ppdb_periods (id BIGSERIAL PRIMARY KEY, school_id UUID REFERENCES schools(id) ON DELETE CASCADE, academic_year TEXT NOT NULL, quota INT DEFAULT 100, is_open BOOLEAN DEFAULT TRUE);
CREATE TABLE ppdb_applicants (id BIGSERIAL PRIMARY KEY, school_id UUID REFERENCES schools(id) ON DELETE CASCADE, period_id BIGINT REFERENCES ppdb_periods(id), reg_number TEXT UNIQUE NOT NULL, pin_hash TEXT NOT NULL, full_name TEXT NOT NULL, track TEXT NOT NULL, status TEXT DEFAULT 'Menunggu verifikasi', created_at TIMESTAMPTZ DEFAULT NOW(), updated_at TIMESTAMPTZ DEFAULT NOW());
CREATE TABLE ppdb_documents (id BIGSERIAL PRIMARY KEY, school_id UUID REFERENCES schools(id) ON DELETE CASCADE, applicant_id BIGINT REFERENCES ppdb_applicants(id) ON DELETE CASCADE, doc_type TEXT NOT NULL, storage_path TEXT NOT NULL, verified BOOLEAN DEFAULT FALSE);
CREATE TABLE ppdb_results (id BIGSERIAL PRIMARY KEY, school_id UUID REFERENCES schools(id) ON DELETE CASCADE, applicant_id BIGINT REFERENCES ppdb_applicants(id) ON DELETE CASCADE, final_status TEXT NOT NULL, notes TEXT, decided_at TIMESTAMPTZ DEFAULT NOW());
CREATE TABLE visitor_logs (id BIGSERIAL PRIMARY KEY, school_id UUID REFERENCES schools(id) ON DELETE CASCADE, path TEXT, visited_at TIMESTAMPTZ DEFAULT NOW());
CREATE TABLE activity_logs (id BIGSERIAL PRIMARY KEY, school_id UUID REFERENCES schools(id) ON DELETE CASCADE, user_id UUID, action TEXT NOT NULL, created_at TIMESTAMPTZ DEFAULT NOW());

CREATE INDEX idx_news_school_status ON news(school_id, status);
CREATE INDEX idx_ppdb_school_status ON ppdb_applicants(school_id, status);
CREATE INDEX idx_students_school_class ON students(school_id, class_id);

ALTER TABLE schools ENABLE ROW LEVEL SECURITY;
ALTER TABLE news ENABLE ROW LEVEL SECURITY;
ALTER TABLE ppdb_applicants ENABLE ROW LEVEL SECURITY;
ALTER TABLE ppdb_documents ENABLE ROW LEVEL SECURITY;

CREATE POLICY public_read_schools ON schools FOR SELECT USING (TRUE);
CREATE POLICY public_read_published_news ON news FOR SELECT USING (status = 'published');
CREATE POLICY auth_manage_news ON news FOR ALL USING (auth.role() = 'authenticated');
CREATE POLICY auth_manage_ppdb ON ppdb_applicants FOR ALL USING (auth.role() = 'authenticated');
CREATE POLICY auth_manage_ppdb_docs ON ppdb_documents FOR ALL USING (auth.role() = 'authenticated');
