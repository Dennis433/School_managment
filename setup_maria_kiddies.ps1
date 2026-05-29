# ================================================
#  Maria Kiddies School - Full Project Setup
#  PowerShell Script - Run from inside school_management folder
# ================================================

Write-Host "Creating project structure..." -ForegroundColor Cyan

New-Item -ItemType Directory -Force -Path "app" | Out-Null
New-Item -ItemType Directory -Force -Path "app/academic" | Out-Null
New-Item -ItemType Directory -Force -Path "app/admin" | Out-Null
New-Item -ItemType Directory -Force -Path "app/auth" | Out-Null
New-Item -ItemType Directory -Force -Path "app/communication" | Out-Null
New-Item -ItemType Directory -Force -Path "app/finance" | Out-Null

Write-Host "Writing files..." -ForegroundColor Cyan

@'
SECRET_KEY=your-secret-key-change-this
DATABASE_URL=sqlite:///maria_kiddies.db
FLASK_ENV=development
FLASK_DEBUG=1
MAIL_SERVER=smtp.gmail.com
MAIL_PORT=587
MAIL_USERNAME=your-email@gmail.com
MAIL_PASSWORD=your-app-password

'@ | Set-Content -Path '.env.example' -Encoding UTF8

@'
from flask import Flask
from config import config
from app.extensions import db, migrate, login_manager


def create_app(config_name='default'):
    app = Flask(__name__)
    app.config.from_object(config[config_name])

    # Init extensions
    db.init_app(app)
    migrate.init_app(app, db)
    login_manager.init_app(app)

    # Register blueprints
    from app.auth import auth as auth_bp
    app.register_blueprint(auth_bp, url_prefix='/auth')

    from app.academic import academic as academic_bp
    app.register_blueprint(academic_bp, url_prefix='/academic')

    from app.finance import finance as finance_bp
    app.register_blueprint(finance_bp, url_prefix='/finance')

    from app.communication import communication as communication_bp
    app.register_blueprint(communication_bp, url_prefix='/communication')

    from app.admin import setup_admin
    setup_admin(app)

    # User loader for Flask-Login
    from app.models import User
    @login_manager.user_loader
    def load_user(user_id):
        return User.query.get(int(user_id))

    # Root redirect
    from flask import redirect, url_for
    @app.route('/')
    def index():
        return redirect(url_for('auth.login'))

    return app

'@ | Set-Content -Path 'app/__init__.py' -Encoding UTF8

@'
from flask import Blueprint
academic = Blueprint('academic', __name__)
from app.academic import routes  # noqa

'@ | Set-Content -Path 'app/academic/__init__.py' -Encoding UTF8

@'

'@ | Set-Content -Path 'app/academic/routes.py' -Encoding UTF8

@'
from flask_admin import Admin
from flask_admin.contrib.sqla import ModelView
from flask import redirect, url_for
from flask_login import current_user


class SecureModelView(ModelView):
    """All admin views require an admin-role login."""
    def is_accessible(self):
        return current_user.is_authenticated and current_user.role == 'admin'

    def inaccessible_callback(self, name, **kwargs):
        return redirect(url_for('auth.login'))


def setup_admin(app):
    from app.extensions import db
    from app.models import (
        User, Teacher, Parent, Student, ClassLevel,
        AcademicSession, Term, Subject, Score,
        Assignment, AssignmentSubmission,
        FeeItem, FeePayment, Announcement, Message
    )

    admin = Admin(
        app,
        name='Maria Kiddies School — Admin',
        template_mode='bootstrap4',
        base_template='admin/base.html',
        url='/admin'
    )

    # ── People ──────────────────────────────────────
    admin.add_view(SecureModelView(User,    db.session, name='Users',    category='People'))
    admin.add_view(SecureModelView(Teacher, db.session, name='Teachers', category='People'))
    admin.add_view(SecureModelView(Parent,  db.session, name='Parents',  category='People'))
    admin.add_view(SecureModelView(Student, db.session, name='Students', category='People'))

    # ── School Structure ────────────────────────────
    admin.add_view(SecureModelView(AcademicSession, db.session, name='Sessions', category='School'))
    admin.add_view(SecureModelView(Term,            db.session, name='Terms',    category='School'))
    admin.add_view(SecureModelView(ClassLevel,      db.session, name='Classes',  category='School'))
    admin.add_view(SecureModelView(Subject,         db.session, name='Subjects', category='School'))

    # ── Academics ───────────────────────────────────
    admin.add_view(SecureModelView(Score,                db.session, name='Scores',      category='Academics'))
    admin.add_view(SecureModelView(Assignment,           db.session, name='Assignments', category='Academics'))
    admin.add_view(SecureModelView(AssignmentSubmission, db.session, name='Submissions', category='Academics'))

    # ── Finance ─────────────────────────────────────
    admin.add_view(SecureModelView(FeeItem,    db.session, name='Fee Items', category='Finance'))
    admin.add_view(SecureModelView(FeePayment, db.session, name='Payments',  category='Finance'))

    # ── Communication ───────────────────────────────
    admin.add_view(SecureModelView(Announcement, db.session, name='Announcements', category='Communication'))
    admin.add_view(SecureModelView(Message,      db.session, name='Messages',      category='Communication'))

'@ | Set-Content -Path 'app/admin/__init__.py' -Encoding UTF8

@'
from flask import Blueprint
auth = Blueprint('auth', __name__)
from app.auth import routes  # noqa

'@ | Set-Content -Path 'app/auth/__init__.py' -Encoding UTF8

@'

'@ | Set-Content -Path 'app/auth/routes.py' -Encoding UTF8

@'
from flask import Blueprint
communication = Blueprint('communication', __name__)
from app.communication import routes  # noqa

'@ | Set-Content -Path 'app/communication/__init__.py' -Encoding UTF8

@'

'@ | Set-Content -Path 'app/communication/routes.py' -Encoding UTF8

@'
from flask_sqlalchemy import SQLAlchemy
from flask_migrate import Migrate
from flask_login import LoginManager

db = SQLAlchemy()
migrate = Migrate()
login_manager = LoginManager()
login_manager.login_view = 'auth.login'
login_manager.login_message = 'Please log in to access this page.'
login_manager.login_message_category = 'info'

'@ | Set-Content -Path 'app/extensions.py' -Encoding UTF8

@'
from flask import Blueprint
finance = Blueprint('finance', __name__)
from app.finance import routes  # noqa

'@ | Set-Content -Path 'app/finance/__init__.py' -Encoding UTF8

@'

'@ | Set-Content -Path 'app/finance/routes.py' -Encoding UTF8

@'
from datetime import datetime
from flask_login import UserMixin
from werkzeug.security import generate_password_hash, check_password_hash
from app.extensions import db


# ─────────────────────────────────────────────
#  AUTH / USERS
# ─────────────────────────────────────────────

class User(UserMixin, db.Model):
    __tablename__ = 'users'

    id          = db.Column(db.Integer, primary_key=True)
    email       = db.Column(db.String(150), unique=True, nullable=False)
    password    = db.Column(db.String(256), nullable=False)
    role        = db.Column(db.String(20), nullable=False)   # admin | teacher | parent
    is_active   = db.Column(db.Boolean, default=True)
    created_at  = db.Column(db.DateTime, default=datetime.utcnow)

    # relationships back to role-specific profiles
    teacher_profile = db.relationship('Teacher', backref='user', uselist=False)
    parent_profile  = db.relationship('Parent',  backref='user', uselist=False)

    def set_password(self, password):
        self.password = generate_password_hash(password)

    def check_password(self, password):
        return check_password_hash(self.password, password)

    def __repr__(self):
        return f'<User {self.email} [{self.role}]>'


# ─────────────────────────────────────────────
#  SCHOOL STRUCTURE
# ─────────────────────────────────────────────

class AcademicSession(db.Model):
    """e.g. 2024/2025"""
    __tablename__ = 'academic_sessions'

    id         = db.Column(db.Integer, primary_key=True)
    name       = db.Column(db.String(20), nullable=False)   # "2024/2025"
    is_current = db.Column(db.Boolean, default=False)
    start_date = db.Column(db.Date)
    end_date   = db.Column(db.Date)

    terms      = db.relationship('Term', backref='session', lazy='dynamic')

    def __repr__(self):
        return f'<Session {self.name}>'


class Term(db.Model):
    """First / Second / Third Term"""
    __tablename__ = 'terms'

    id         = db.Column(db.Integer, primary_key=True)
    name       = db.Column(db.String(20), nullable=False)   # "First Term"
    session_id = db.Column(db.Integer, db.ForeignKey('academic_sessions.id'))
    is_current = db.Column(db.Boolean, default=False)
    start_date = db.Column(db.Date)
    end_date   = db.Column(db.Date)

    def __repr__(self):
        return f'<Term {self.name} – {self.session}>'


class ClassLevel(db.Model):
    """e.g. Nursery 1, Primary 3, JSS 2"""
    __tablename__ = 'class_levels'

    id       = db.Column(db.Integer, primary_key=True)
    name     = db.Column(db.String(50), nullable=False)    # "Primary 3"
    section  = db.Column(db.String(20))                    # "Primary" | "Nursery" | "Secondary"
    order    = db.Column(db.Integer, default=0)            # for sorting

    students  = db.relationship('Student', backref='class_level', lazy='dynamic')
    subjects  = db.relationship('Subject', backref='class_level', lazy='dynamic')
    fee_items = db.relationship('FeeItem', backref='class_level', lazy='dynamic')

    def __repr__(self):
        return f'<Class {self.name}>'


class Subject(db.Model):
    __tablename__ = 'subjects'

    id             = db.Column(db.Integer, primary_key=True)
    name           = db.Column(db.String(100), nullable=False)
    class_level_id = db.Column(db.Integer, db.ForeignKey('class_levels.id'))
    teacher_id     = db.Column(db.Integer, db.ForeignKey('teachers.id'), nullable=True)

    scores      = db.relationship('Score', backref='subject', lazy='dynamic')
    assignments = db.relationship('Assignment', backref='subject', lazy='dynamic')

    def __repr__(self):
        return f'<Subject {self.name}>'


# ─────────────────────────────────────────────
#  PEOPLE
# ─────────────────────────────────────────────

class Teacher(db.Model):
    __tablename__ = 'teachers'

    id           = db.Column(db.Integer, primary_key=True)
    user_id      = db.Column(db.Integer, db.ForeignKey('users.id'), nullable=True)
    first_name   = db.Column(db.String(80), nullable=False)
    last_name    = db.Column(db.String(80), nullable=False)
    phone        = db.Column(db.String(20))
    email        = db.Column(db.String(150))
    qualification= db.Column(db.String(100))
    date_joined  = db.Column(db.Date)
    is_active    = db.Column(db.Boolean, default=True)
    photo        = db.Column(db.String(200))

    subjects          = db.relationship('Subject', backref='teacher', lazy='dynamic')
    announcements     = db.relationship('Announcement', backref='teacher', lazy='dynamic')
    assignments_given = db.relationship('Assignment', backref='teacher', lazy='dynamic')

    @property
    def full_name(self):
        return f'{self.first_name} {self.last_name}'

    def __repr__(self):
        return f'<Teacher {self.full_name}>'


class Parent(db.Model):
    __tablename__ = 'parents'

    id         = db.Column(db.Integer, primary_key=True)
    user_id    = db.Column(db.Integer, db.ForeignKey('users.id'), nullable=True)
    first_name = db.Column(db.String(80), nullable=False)
    last_name  = db.Column(db.String(80), nullable=False)
    phone      = db.Column(db.String(20))
    email      = db.Column(db.String(150))
    address    = db.Column(db.Text)
    occupation = db.Column(db.String(100))

    children   = db.relationship('Student', backref='parent', lazy='dynamic')
    messages   = db.relationship('Message', backref='parent', lazy='dynamic')

    @property
    def full_name(self):
        return f'{self.first_name} {self.last_name}'

    def __repr__(self):
        return f'<Parent {self.full_name}>'


class Student(db.Model):
    __tablename__ = 'students'

    id               = db.Column(db.Integer, primary_key=True)
    admission_number = db.Column(db.String(20), unique=True, nullable=False)
    first_name       = db.Column(db.String(80), nullable=False)
    last_name        = db.Column(db.String(80), nullable=False)
    date_of_birth    = db.Column(db.Date)
    gender           = db.Column(db.String(10))
    class_level_id   = db.Column(db.Integer, db.ForeignKey('class_levels.id'))
    parent_id        = db.Column(db.Integer, db.ForeignKey('parents.id'), nullable=True)
    admission_date   = db.Column(db.Date, default=datetime.utcnow)
    is_active        = db.Column(db.Boolean, default=True)
    photo            = db.Column(db.String(200))
    blood_group      = db.Column(db.String(5))
    medical_notes    = db.Column(db.Text)

    scores              = db.relationship('Score', backref='student', lazy='dynamic')
    fee_payments        = db.relationship('FeePayment', backref='student', lazy='dynamic')
    assignment_submissions = db.relationship('AssignmentSubmission', backref='student', lazy='dynamic')

    @property
    def full_name(self):
        return f'{self.first_name} {self.last_name}'

    def __repr__(self):
        return f'<Student {self.admission_number} – {self.full_name}>'


# ─────────────────────────────────────────────
#  ACADEMIC — SCORES & REPORT CARDS
# ─────────────────────────────────────────────

class Score(db.Model):
    """
    Stores CA (continuous assessment) and exam scores per student per subject per term.
    CA is broken into ca1, ca2, ca3 (e.g. test, assignment, project).
    Total = ca1 + ca2 + ca3 + exam  (max 100).
    """
    __tablename__ = 'scores'

    id         = db.Column(db.Integer, primary_key=True)
    student_id = db.Column(db.Integer, db.ForeignKey('students.id'), nullable=False)
    subject_id = db.Column(db.Integer, db.ForeignKey('subjects.id'), nullable=False)
    term_id    = db.Column(db.Integer, db.ForeignKey('terms.id'),    nullable=False)

    ca1        = db.Column(db.Float, default=0)   # 1st CA  (max 10)
    ca2        = db.Column(db.Float, default=0)   # 2nd CA  (max 10)
    ca3        = db.Column(db.Float, default=0)   # 3rd CA  (max 10)
    exam       = db.Column(db.Float, default=0)   # Exam    (max 70)

    teacher_remark = db.Column(db.String(200))
    created_at     = db.Column(db.DateTime, default=datetime.utcnow)
    updated_at     = db.Column(db.DateTime, default=datetime.utcnow, onupdate=datetime.utcnow)

    term    = db.relationship('Term')

    @property
    def total(self):
        return (self.ca1 or 0) + (self.ca2 or 0) + (self.ca3 or 0) + (self.exam or 0)

    @property
    def ca_total(self):
        return (self.ca1 or 0) + (self.ca2 or 0) + (self.ca3 or 0)

    @property
    def grade(self):
        t = self.total
        if t >= 75: return 'A'
        if t >= 60: return 'B'
        if t >= 50: return 'C'
        if t >= 40: return 'D'
        return 'F'

    @property
    def remark(self):
        t = self.total
        if t >= 75: return 'Excellent'
        if t >= 60: return 'Very Good'
        if t >= 50: return 'Good'
        if t >= 40: return 'Pass'
        return 'Fail'

    __table_args__ = (
        db.UniqueConstraint('student_id', 'subject_id', 'term_id', name='uq_score'),
    )

    def __repr__(self):
        return f'<Score student={self.student_id} subject={self.subject_id} total={self.total}>'


# ─────────────────────────────────────────────
#  ASSIGNMENTS (tracked by parents)
# ─────────────────────────────────────────────

class Assignment(db.Model):
    __tablename__ = 'assignments'

    id             = db.Column(db.Integer, primary_key=True)
    title          = db.Column(db.String(200), nullable=False)
    description    = db.Column(db.Text)
    subject_id     = db.Column(db.Integer, db.ForeignKey('subjects.id'), nullable=False)
    teacher_id     = db.Column(db.Integer, db.ForeignKey('teachers.id'), nullable=False)
    term_id        = db.Column(db.Integer, db.ForeignKey('terms.id'),    nullable=False)
    class_level_id = db.Column(db.Integer, db.ForeignKey('class_levels.id'), nullable=False)
    due_date       = db.Column(db.Date, nullable=False)
    max_score      = db.Column(db.Float, default=10)
    created_at     = db.Column(db.DateTime, default=datetime.utcnow)

    term        = db.relationship('Term')
    class_level = db.relationship('ClassLevel')
    submissions = db.relationship('AssignmentSubmission', backref='assignment', lazy='dynamic')

    def __repr__(self):
        return f'<Assignment {self.title}>'


class AssignmentSubmission(db.Model):
    """Tracks whether a student submitted an assignment and their score."""
    __tablename__ = 'assignment_submissions'

    id            = db.Column(db.Integer, primary_key=True)
    assignment_id = db.Column(db.Integer, db.ForeignKey('assignments.id'), nullable=False)
    student_id    = db.Column(db.Integer, db.ForeignKey('students.id'),    nullable=False)
    status        = db.Column(db.String(20), default='pending')  # pending | submitted | graded | missing
    score         = db.Column(db.Float, nullable=True)
    teacher_remark= db.Column(db.String(300))
    submitted_at  = db.Column(db.DateTime, nullable=True)
    graded_at     = db.Column(db.DateTime, nullable=True)

    __table_args__ = (
        db.UniqueConstraint('assignment_id', 'student_id', name='uq_submission'),
    )

    def __repr__(self):
        return f'<Submission assign={self.assignment_id} student={self.student_id} [{self.status}]>'


# ─────────────────────────────────────────────
#  FINANCE
# ─────────────────────────────────────────────

class FeeItem(db.Model):
    """A type of fee (e.g. School Fees, Books, Uniform) for a class level."""
    __tablename__ = 'fee_items'

    id             = db.Column(db.Integer, primary_key=True)
    name           = db.Column(db.String(100), nullable=False)
    amount         = db.Column(db.Float, nullable=False)
    class_level_id = db.Column(db.Integer, db.ForeignKey('class_levels.id'), nullable=False)
    term_id        = db.Column(db.Integer, db.ForeignKey('terms.id'), nullable=True)
    is_compulsory  = db.Column(db.Boolean, default=True)
    description    = db.Column(db.Text)

    payments = db.relationship('FeePayment', backref='fee_item', lazy='dynamic')

    def __repr__(self):
        return f'<FeeItem {self.name} ₦{self.amount}>'


class FeePayment(db.Model):
    __tablename__ = 'fee_payments'

    id             = db.Column(db.Integer, primary_key=True)
    student_id     = db.Column(db.Integer, db.ForeignKey('students.id'),  nullable=False)
    fee_item_id    = db.Column(db.Integer, db.ForeignKey('fee_items.id'), nullable=False)
    amount_paid    = db.Column(db.Float, nullable=False)
    payment_date   = db.Column(db.DateTime, default=datetime.utcnow)
    receipt_number = db.Column(db.String(30), unique=True)
    payment_method = db.Column(db.String(30))   # cash | bank_transfer | pos
    recorded_by    = db.Column(db.Integer, db.ForeignKey('users.id'))
    notes          = db.Column(db.Text)

    def __repr__(self):
        return f'<Payment ₦{self.amount_paid} – {self.receipt_number}>'


# ─────────────────────────────────────────────
#  COMMUNICATION
# ─────────────────────────────────────────────

class Announcement(db.Model):
    """School-wide or class-specific announcements posted by admin/teacher."""
    __tablename__ = 'announcements'

    id             = db.Column(db.Integer, primary_key=True)
    title          = db.Column(db.String(200), nullable=False)
    body           = db.Column(db.Text, nullable=False)
    teacher_id     = db.Column(db.Integer, db.ForeignKey('teachers.id'), nullable=True)
    class_level_id = db.Column(db.Integer, db.ForeignKey('class_levels.id'), nullable=True)  # None = all classes
    is_published   = db.Column(db.Boolean, default=True)
    created_at     = db.Column(db.DateTime, default=datetime.utcnow)

    class_level = db.relationship('ClassLevel')

    def __repr__(self):
        return f'<Announcement {self.title}>'


class Message(db.Model):
    """Direct messages between parents and teachers/admin."""
    __tablename__ = 'messages'

    id          = db.Column(db.Integer, primary_key=True)
    parent_id   = db.Column(db.Integer, db.ForeignKey('parents.id'),  nullable=False)
    teacher_id  = db.Column(db.Integer, db.ForeignKey('teachers.id'), nullable=True)
    subject     = db.Column(db.String(200))
    body        = db.Column(db.Text, nullable=False)
    sender_role = db.Column(db.String(20))   # parent | teacher | admin
    is_read     = db.Column(db.Boolean, default=False)
    created_at  = db.Column(db.DateTime, default=datetime.utcnow)

    teacher = db.relationship('Teacher')

    def __repr__(self):
        return f'<Message from={self.sender_role} [{self.subject}]>'

'@ | Set-Content -Path 'app/models.py' -Encoding UTF8

@'
import os
from dotenv import load_dotenv

load_dotenv()

class Config:
    SECRET_KEY = os.environ.get('SECRET_KEY', 'maria-kiddies-dev-key-change-in-production')
    SQLALCHEMY_DATABASE_URI = os.environ.get('DATABASE_URL', 'sqlite:///maria_kiddies.db')
    SQLALCHEMY_TRACK_MODIFICATIONS = False
    FLASK_ADMIN_SWATCH = 'cerulean'
    SCHOOL_NAME = 'Maria Kiddies School'
    SCHOOL_TAGLINE = 'Nurturing Minds, Building Futures'

class DevelopmentConfig(Config):
    DEBUG = True

class ProductionConfig(Config):
    DEBUG = False

config = {
    'development': DevelopmentConfig,
    'production': ProductionConfig,
    'default': DevelopmentConfig
}

'@ | Set-Content -Path 'config.py' -Encoding UTF8

@'
Flask==3.0.3
Flask-SQLAlchemy==3.1.1
Flask-Migrate==4.0.7
Flask-Login==0.6.3
Flask-WTF==1.2.1
Flask-Admin==1.6.1
WTForms==3.1.2
python-dotenv==1.0.1
Werkzeug==3.0.3
email-validator==2.2.0
Pillow==10.4.0

'@ | Set-Content -Path 'requirements.txt' -Encoding UTF8

@'
from app import create_app
from app.extensions import db
from app.models import User, ClassLevel, AcademicSession, Term

app = create_app('development')


@app.shell_context_processor
def make_shell_context():
    return dict(db=db, app=app)


@app.cli.command('seed')
def seed_db():
    """Seed the database with initial data for Maria Kiddies School."""
    with app.app_context():
        db.create_all()

        # Create admin user
        if not User.query.filter_by(email='admin@mariakiddies.com').first():
            admin = User(email='admin@mariakiddies.com', role='admin')
            admin.set_password('admin123')
            db.session.add(admin)
            print('✓ Admin user created: admin@mariakiddies.com / admin123')

        # Create class levels
        classes = [
            ('Creche',     'Nursery',    1),
            ('Nursery 1',  'Nursery',    2),
            ('Nursery 2',  'Nursery',    3),
            ('KG 1',       'Nursery',    4),
            ('KG 2',       'Nursery',    5),
            ('Primary 1',  'Primary',    6),
            ('Primary 2',  'Primary',    7),
            ('Primary 3',  'Primary',    8),
            ('Primary 4',  'Primary',    9),
            ('Primary 5',  'Primary',   10),
            ('Primary 6',  'Primary',   11),
            ('JSS 1',      'Secondary', 12),
            ('JSS 2',      'Secondary', 13),
            ('JSS 3',      'Secondary', 14),
        ]
        for name, section, order in classes:
            if not ClassLevel.query.filter_by(name=name).first():
                db.session.add(ClassLevel(name=name, section=section, order=order))

        # Create current session and terms
        session = AcademicSession.query.filter_by(name='2024/2025').first()
        if not session:
            session = AcademicSession(name='2024/2025', is_current=True)
            db.session.add(session)
            db.session.flush()
            terms = [
                ('First Term',  True),
                ('Second Term', False),
                ('Third Term',  False),
            ]
            for t_name, is_current in terms:
                db.session.add(Term(name=t_name, session_id=session.id, is_current=is_current))
            print('✓ 2024/2025 session + 3 terms created')

        db.session.commit()
        print('✓ All classes created')
        print('\n🎉 Database seeded for Maria Kiddies School!')
        print('   Visit: http://127.0.0.1:5000/admin')
        print('   Login: admin@mariakiddies.com / admin123')


if __name__ == '__main__':
    app.run(debug=True)

'@ | Set-Content -Path 'run.py' -Encoding UTF8

Write-Host ""
Write-Host "All files created for Maria Kiddies School!" -ForegroundColor Green
Write-Host ""
Write-Host "Next steps:" -ForegroundColor Yellow
Write-Host "  1. pip install -r requirements.txt"
Write-Host "  2. copy .env.example .env"
Write-Host "  3. flask --app run seed"
Write-Host "  4. python run.py"
Write-Host ""
Write-Host "Then open: http://127.0.0.1:5000/admin" -ForegroundColor Cyan
Write-Host "Login:     admin@mariakiddies.com / admin123" -ForegroundColor Cyan