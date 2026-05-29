# Maria Kiddies School - Enrollment Code System
Write-Host "Applying enrollment code system..." -ForegroundColor Cyan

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
    role        = db.Column(db.String(20), nullable=False)
    is_active   = db.Column(db.Boolean, default=True)
    created_at  = db.Column(db.DateTime, default=datetime.utcnow)

    teacher_profile = db.relationship('Teacher', backref='user', uselist=False)
    parent_profile  = db.relationship('Parent',  backref='user', uselist=False)

    def set_password(self, password):
        self.password = generate_password_hash(password)

    def check_password(self, password):
        return check_password_hash(self.password, password)

    def __repr__(self):
        return f'<User {self.email} [{self.role}]>'


# ─────────────────────────────────────────────
#  ENROLLMENT CODE
# ─────────────────────────────────────────────

class EnrollmentCode(db.Model):
    """
    5-digit codes the admin physically hands to parents.
    Each code is single-use and tied to a specific student.
    """
    __tablename__ = 'enrollment_codes'

    id         = db.Column(db.Integer, primary_key=True)
    code       = db.Column(db.String(5), unique=True, nullable=False)
    student_id = db.Column(db.Integer, db.ForeignKey('students.id'), nullable=False)
    is_used    = db.Column(db.Boolean, default=False)
    used_at    = db.Column(db.DateTime, nullable=True)
    created_at = db.Column(db.DateTime, default=datetime.utcnow)
    notes      = db.Column(db.String(200))

    student = db.relationship('Student', backref='enrollment_code', uselist=False)

    def __repr__(self):
        return f'<EnrollmentCode {self.code} – student={self.student_id} used={self.is_used}>'


# ─────────────────────────────────────────────
#  SCHOOL STRUCTURE
# ─────────────────────────────────────────────

class AcademicSession(db.Model):
    __tablename__ = 'academic_sessions'

    id         = db.Column(db.Integer, primary_key=True)
    name       = db.Column(db.String(20), nullable=False)
    is_current = db.Column(db.Boolean, default=False)
    start_date = db.Column(db.Date)
    end_date   = db.Column(db.Date)

    terms = db.relationship('Term', backref='session', lazy='dynamic')

    def __repr__(self):
        return f'<Session {self.name}>'


class Term(db.Model):
    __tablename__ = 'terms'

    id         = db.Column(db.Integer, primary_key=True)
    name       = db.Column(db.String(20), nullable=False)
    session_id = db.Column(db.Integer, db.ForeignKey('academic_sessions.id'))
    is_current = db.Column(db.Boolean, default=False)
    start_date = db.Column(db.Date)
    end_date   = db.Column(db.Date)

    def __repr__(self):
        return f'<Term {self.name}>'


class ClassLevel(db.Model):
    __tablename__ = 'class_levels'

    id      = db.Column(db.Integer, primary_key=True)
    name    = db.Column(db.String(50), nullable=False)
    section = db.Column(db.String(20))
    order   = db.Column(db.Integer, default=0)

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

    id            = db.Column(db.Integer, primary_key=True)
    user_id       = db.Column(db.Integer, db.ForeignKey('users.id'), nullable=True)
    first_name    = db.Column(db.String(80), nullable=False)
    last_name     = db.Column(db.String(80), nullable=False)
    phone         = db.Column(db.String(20))
    email         = db.Column(db.String(150))
    qualification = db.Column(db.String(100))
    date_joined   = db.Column(db.Date)
    is_active     = db.Column(db.Boolean, default=True)
    photo         = db.Column(db.String(200))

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

    children = db.relationship('Student', backref='parent', lazy='dynamic')
    messages = db.relationship('Message', backref='parent', lazy='dynamic')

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

    scores                 = db.relationship('Score', backref='student', lazy='dynamic')
    fee_payments           = db.relationship('FeePayment', backref='student', lazy='dynamic')
    assignment_submissions = db.relationship('AssignmentSubmission', backref='student', lazy='dynamic')

    @property
    def full_name(self):
        return f'{self.first_name} {self.last_name}'

    def __repr__(self):
        return f'<Student {self.admission_number} - {self.full_name}>'


# ─────────────────────────────────────────────
#  ACADEMIC
# ─────────────────────────────────────────────

class Score(db.Model):
    __tablename__ = 'scores'

    id         = db.Column(db.Integer, primary_key=True)
    student_id = db.Column(db.Integer, db.ForeignKey('students.id'), nullable=False)
    subject_id = db.Column(db.Integer, db.ForeignKey('subjects.id'), nullable=False)
    term_id    = db.Column(db.Integer, db.ForeignKey('terms.id'),    nullable=False)

    ca1  = db.Column(db.Float, default=0)
    ca2  = db.Column(db.Float, default=0)
    ca3  = db.Column(db.Float, default=0)
    exam = db.Column(db.Float, default=0)

    teacher_remark = db.Column(db.String(200))
    created_at     = db.Column(db.DateTime, default=datetime.utcnow)
    updated_at     = db.Column(db.DateTime, default=datetime.utcnow, onupdate=datetime.utcnow)

    term = db.relationship('Term')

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


class AssignmentSubmission(db.Model):
    __tablename__ = 'assignment_submissions'

    id             = db.Column(db.Integer, primary_key=True)
    assignment_id  = db.Column(db.Integer, db.ForeignKey('assignments.id'), nullable=False)
    student_id     = db.Column(db.Integer, db.ForeignKey('students.id'),    nullable=False)
    status         = db.Column(db.String(20), default='pending')
    score          = db.Column(db.Float, nullable=True)
    teacher_remark = db.Column(db.String(300))
    submitted_at   = db.Column(db.DateTime, nullable=True)
    graded_at      = db.Column(db.DateTime, nullable=True)

    __table_args__ = (
        db.UniqueConstraint('assignment_id', 'student_id', name='uq_submission'),
    )


# ─────────────────────────────────────────────
#  FINANCE
# ─────────────────────────────────────────────

class FeeItem(db.Model):
    __tablename__ = 'fee_items'

    id             = db.Column(db.Integer, primary_key=True)
    name           = db.Column(db.String(100), nullable=False)
    amount         = db.Column(db.Float, nullable=False)
    class_level_id = db.Column(db.Integer, db.ForeignKey('class_levels.id'), nullable=False)
    term_id        = db.Column(db.Integer, db.ForeignKey('terms.id'), nullable=True)
    is_compulsory  = db.Column(db.Boolean, default=True)
    description    = db.Column(db.Text)

    payments = db.relationship('FeePayment', backref='fee_item', lazy='dynamic')


class FeePayment(db.Model):
    __tablename__ = 'fee_payments'

    id             = db.Column(db.Integer, primary_key=True)
    student_id     = db.Column(db.Integer, db.ForeignKey('students.id'),  nullable=False)
    fee_item_id    = db.Column(db.Integer, db.ForeignKey('fee_items.id'), nullable=False)
    amount_paid    = db.Column(db.Float, nullable=False)
    payment_date   = db.Column(db.DateTime, default=datetime.utcnow)
    receipt_number = db.Column(db.String(30), unique=True)
    payment_method = db.Column(db.String(30))
    recorded_by    = db.Column(db.Integer, db.ForeignKey('users.id'))
    notes          = db.Column(db.Text)


# ─────────────────────────────────────────────
#  COMMUNICATION
# ─────────────────────────────────────────────

class Announcement(db.Model):
    __tablename__ = 'announcements'

    id             = db.Column(db.Integer, primary_key=True)
    title          = db.Column(db.String(200), nullable=False)
    body           = db.Column(db.Text, nullable=False)
    teacher_id     = db.Column(db.Integer, db.ForeignKey('teachers.id'), nullable=True)
    class_level_id = db.Column(db.Integer, db.ForeignKey('class_levels.id'), nullable=True)
    is_published   = db.Column(db.Boolean, default=True)
    created_at     = db.Column(db.DateTime, default=datetime.utcnow)

    class_level = db.relationship('ClassLevel')


class Message(db.Model):
    __tablename__ = 'messages'

    id          = db.Column(db.Integer, primary_key=True)
    parent_id   = db.Column(db.Integer, db.ForeignKey('parents.id'),  nullable=False)
    teacher_id  = db.Column(db.Integer, db.ForeignKey('teachers.id'), nullable=True)
    subject     = db.Column(db.String(200))
    body        = db.Column(db.Text, nullable=False)
    sender_role = db.Column(db.String(20))
    is_read     = db.Column(db.Boolean, default=False)
    created_at  = db.Column(db.DateTime, default=datetime.utcnow)

    teacher = db.relationship('Teacher')

'@ | Set-Content -Path 'app\models.py' -Encoding UTF8

@'
from flask_admin import Admin
from flask_admin.contrib.sqla import ModelView
from flask import redirect, url_for
from flask_login import current_user


class SecureModelView(ModelView):
    def is_accessible(self):
        return current_user.is_authenticated and current_user.role == 'admin'

    def inaccessible_callback(self, name, **kwargs):
        return redirect(url_for('auth.login'))


class EnrollmentCodeView(SecureModelView):
    column_list         = ('code', 'student', 'is_used', 'used_at', 'created_at', 'notes')
    column_searchable_list = ('code',)
    column_filters      = ('is_used',)
    form_columns        = ('code', 'student', 'notes')
    column_labels       = {'is_used': 'Used?', 'used_at': 'Used On'}
    page_size           = 50

    def on_model_change(self, form, model, is_created):
        if is_created:
            model.code = model.code.strip().upper()


def setup_admin(app):
    from app.extensions import db
    from app.models import (
        User, Teacher, Parent, Student, ClassLevel,
        AcademicSession, Term, Subject, Score,
        Assignment, AssignmentSubmission,
        FeeItem, FeePayment, Announcement, Message,
        EnrollmentCode
    )

    admin = Admin(
        app,
        name='Maria Kiddies School - Admin',
        template_mode='bootstrap4',
        url='/admin'
    )

    admin.add_view(SecureModelView(User,    db.session, name='Users',    category='People'))
    admin.add_view(SecureModelView(Teacher, db.session, name='Teachers', category='People'))
    admin.add_view(SecureModelView(Parent,  db.session, name='Parents',  category='People'))
    admin.add_view(SecureModelView(Student, db.session, name='Students', category='People'))

    admin.add_view(EnrollmentCodeView(EnrollmentCode, db.session, name='Enrollment Codes', category='People'))

    admin.add_view(SecureModelView(AcademicSession, db.session, name='Sessions', category='School'))
    admin.add_view(SecureModelView(Term,            db.session, name='Terms',    category='School'))
    admin.add_view(SecureModelView(ClassLevel,      db.session, name='Classes',  category='School'))
    admin.add_view(SecureModelView(Subject,         db.session, name='Subjects', category='School'))

    admin.add_view(SecureModelView(Score,                db.session, name='Scores',      category='Academics'))
    admin.add_view(SecureModelView(Assignment,           db.session, name='Assignments', category='Academics'))
    admin.add_view(SecureModelView(AssignmentSubmission, db.session, name='Submissions', category='Academics'))

    admin.add_view(SecureModelView(FeeItem,    db.session, name='Fee Items', category='Finance'))
    admin.add_view(SecureModelView(FeePayment, db.session, name='Payments',  category='Finance'))

    admin.add_view(SecureModelView(Announcement, db.session, name='Announcements', category='Communication'))
    admin.add_view(SecureModelView(Message,      db.session, name='Messages',      category='Communication'))

'@ | Set-Content -Path 'app\admin\__init__.py' -Encoding UTF8

@'
from flask_wtf import FlaskForm
from wtforms import StringField, PasswordField
from wtforms.validators import DataRequired, Length, EqualTo

class LoginForm(FlaskForm):
    email    = StringField('Email',    validators=[DataRequired()])
    password = PasswordField('Password', validators=[DataRequired()])

class SignupForm(FlaskForm):
    enrollment_code = StringField('Enrollment Code', validators=[DataRequired(), Length(min=5, max=5, message='Code must be exactly 5 digits')])
    first_name      = StringField('First Name',      validators=[DataRequired(), Length(min=2, max=80)])
    last_name       = StringField('Last Name',        validators=[DataRequired(), Length(min=2, max=80)])
    phone           = StringField('Phone Number',     validators=[DataRequired()])
    email           = StringField('Email Address',    validators=[DataRequired()])
    password        = PasswordField('Password',       validators=[DataRequired(), Length(min=6)])
    confirm         = PasswordField('Confirm Password', validators=[DataRequired(), EqualTo('password', message='Passwords must match')])

'@ | Set-Content -Path 'app\auth\forms.py' -Encoding UTF8

@'
from datetime import datetime
from flask import render_template, redirect, url_for, flash, request
from flask_login import login_user, logout_user, login_required
from app.auth import auth
from app.auth.forms import LoginForm, SignupForm
from app.models import User, Parent, EnrollmentCode
from app.extensions import db


@auth.route('/login', methods=['GET', 'POST'])
def login():
    form = LoginForm()
    if form.validate_on_submit():
        email = form.email.data.strip().lower()
        user = User.query.filter(User.email.ilike(email)).first()
        if user and user.check_password(form.password.data) and user.is_active:
            login_user(user)
            flash('Welcome back!', 'success')
            next_page = request.args.get('next')
            if next_page:
                return redirect(next_page)
            if user.role == 'parent':
                return redirect(url_for('parent_portal.index'))
            return redirect(url_for('dashboard.index'))
        flash('Invalid email or password.', 'danger')
    return render_template('auth/login.html', form=form)


@auth.route('/signup', methods=['GET', 'POST'])
def signup():
    form = SignupForm()
    if form.validate_on_submit():
        code_input = form.enrollment_code.data.strip().upper()
        email      = form.email.data.strip().lower()

        # 1. Check enrollment code exists and is not used
        code = EnrollmentCode.query.filter_by(code=code_input, is_used=False).first()
        if not code:
            flash('Invalid or already used enrollment code. Please check with the school.', 'danger')
            return render_template('auth/signup.html', form=form)

        # 2. Check email not already taken
        if User.query.filter(User.email.ilike(email)).first():
            flash('An account with that email already exists.', 'danger')
            return render_template('auth/signup.html', form=form)

        # 3. Create user
        user = User(email=email, role='parent', is_active=True)
        user.set_password(form.password.data)
        db.session.add(user)
        db.session.flush()

        # 4. Create parent profile and link to student via the code
        parent = Parent(
            user_id=user.id,
            first_name=form.first_name.data.strip(),
            last_name=form.last_name.data.strip(),
            phone=form.phone.data.strip(),
            email=email,
        )
        db.session.add(parent)
        db.session.flush()

        # 5. Link student to this parent
        student = code.student
        student.parent_id = parent.id

        # 6. Mark code as used
        code.is_used   = True
        code.used_at   = datetime.utcnow()

        db.session.commit()

        flash(f'Account created! Your child {student.full_name} has been linked to your account.', 'success')
        return redirect(url_for('auth.login'))

    return render_template('auth/signup.html', form=form)


@auth.route('/logout')
@login_required
def logout():
    logout_user()
    flash('You have been logged out.', 'info')
    return redirect(url_for('auth.login'))

'@ | Set-Content -Path 'app\auth\routes.py' -Encoding UTF8

@'
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>Create Account - Maria Kiddies School</title>
  <link rel="preconnect" href="https://fonts.googleapis.com">
  <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
  <link href="https://fonts.googleapis.com/css2?family=Plus+Jakarta+Sans:wght@400;500;600;700&family=Fraunces:ital,wght@0,700;1,400&display=swap" rel="stylesheet">
  <link rel="stylesheet" href="{{ url_for('static', filename='css/main.css') }}">
</head>
<body>
<div class="login-page">

  <div class="login-left">
    <div class="big-badge">M</div>
    <h1>Maria Kiddies School</h1>
    <p>Create your parent account to track your child's progress</p>
  </div>

  <div class="login-right" style="width:520px;overflow-y:auto;">
    <div class="login-form-wrap">
      <h2>Create account</h2>
      <p class="sub">Parent registration - fill in your details below</p>

      {% with messages = get_flashed_messages(with_categories=true) %}
        {% if messages %}
          {% for category, message in messages %}
            <div class="alert alert-{{ category }}">{{ message }}</div>
          {% endfor %}
        {% endif %}
      {% endwith %}

      <form method="POST" action="{{ url_for('auth.signup') }}">
        {{ form.hidden_tag() }}

        <!-- Enrollment code prominently at top -->
        <div class="form-group">
          <label>Enrollment Code</label>
          {{ form.enrollment_code(placeholder='5-digit code from school', style='letter-spacing:6px;font-size:18px;font-weight:700;text-align:center;text-transform:uppercase;') }}
          {% if form.enrollment_code.errors %}
            <div style="color:#dc2626;font-size:12px;margin-top:4px;">{{ form.enrollment_code.errors[0] }}</div>
          {% endif %}
          <div style="font-size:12px;color:#6b7280;margin-top:5px;">Enter the 5-digit code given to you at the school office.</div>
        </div>

        <div style="border-top:1px solid #e5e7eb;margin:20px 0 18px;"></div>

        <div style="display:grid;grid-template-columns:1fr 1fr;gap:14px;">
          <div class="form-group">
            <label>First Name</label>
            {{ form.first_name(placeholder='e.g. Amaka') }}
            {% if form.first_name.errors %}
              <div style="color:#dc2626;font-size:12px;margin-top:4px;">{{ form.first_name.errors[0] }}</div>
            {% endif %}
          </div>
          <div class="form-group">
            <label>Last Name</label>
            {{ form.last_name(placeholder='e.g. Okafor') }}
            {% if form.last_name.errors %}
              <div style="color:#dc2626;font-size:12px;margin-top:4px;">{{ form.last_name.errors[0] }}</div>
            {% endif %}
          </div>
        </div>

        <div class="form-group">
          <label>Phone Number</label>
          {{ form.phone(placeholder='e.g. 08012345678') }}
          {% if form.phone.errors %}
            <div style="color:#dc2626;font-size:12px;margin-top:4px;">{{ form.phone.errors[0] }}</div>
          {% endif %}
        </div>

        <div class="form-group">
          <label>Email Address</label>
          {{ form.email(placeholder='your@email.com') }}
          {% if form.email.errors %}
            <div style="color:#dc2626;font-size:12px;margin-top:4px;">{{ form.email.errors[0] }}</div>
          {% endif %}
        </div>

        <div style="display:grid;grid-template-columns:1fr 1fr;gap:14px;">
          <div class="form-group">
            <label>Password</label>
            {{ form.password(placeholder='Min. 6 characters') }}
            {% if form.password.errors %}
              <div style="color:#dc2626;font-size:12px;margin-top:4px;">{{ form.password.errors[0] }}</div>
            {% endif %}
          </div>
          <div class="form-group">
            <label>Confirm Password</label>
            {{ form.confirm(placeholder='Repeat password') }}
            {% if form.confirm.errors %}
              <div style="color:#dc2626;font-size:12px;margin-top:4px;">{{ form.confirm.errors[0] }}</div>
            {% endif %}
          </div>
        </div>

        <button type="submit" class="btn btn-primary">Create Account</button>
      </form>

      <div style="text-align:center;margin-top:24px;font-size:13px;color:#6b7280;">
        Already have an account?
        <a href="{{ url_for('auth.login') }}" style="color:var(--green);font-weight:600;">Sign in</a>
      </div>
    </div>
  </div>

</div>
</body>
</html>

'@ | Set-Content -Path 'app\templates\auth\signup.html' -Encoding UTF8

@'
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>Login - Maria Kiddies School</title>
  <link rel="preconnect" href="https://fonts.googleapis.com">
  <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
  <link href="https://fonts.googleapis.com/css2?family=Plus+Jakarta+Sans:wght@400;500;600;700&family=Fraunces:ital,wght@0,700;1,400&display=swap" rel="stylesheet">
  <link rel="stylesheet" href="{{ url_for('static', filename='css/main.css') }}">
</head>
<body>
<div class="login-page">

  <div class="login-left">
    <div class="big-badge">M</div>
    <h1>Maria Kiddies School</h1>
    <p>Nurturing Minds, Building Futures</p>
  </div>

  <div class="login-right">
    <div class="login-form-wrap">
      <h2>Welcome back</h2>
      <p class="sub">Sign in to your school portal</p>

      {% with messages = get_flashed_messages(with_categories=true) %}
        {% if messages %}
          {% for category, message in messages %}
            <div class="alert alert-{{ category }}">{{ message }}</div>
          {% endfor %}
        {% endif %}
      {% endwith %}

      <form method="POST" action="{{ url_for('auth.login') }}">
        {{ form.hidden_tag() }}
        <div class="form-group">
          <label>Email address</label>
          {{ form.email(placeholder='your@email.com') }}
          {% if form.email.errors %}
            <div style="color:#dc2626;font-size:12px;margin-top:4px;">{{ form.email.errors[0] }}</div>
          {% endif %}
        </div>
        <div class="form-group">
          <label>Password</label>
          {{ form.password(placeholder='Enter your password') }}
          {% if form.password.errors %}
            <div style="color:#dc2626;font-size:12px;margin-top:4px;">{{ form.password.errors[0] }}</div>
          {% endif %}
        </div>
        <button type="submit" class="btn btn-primary">Sign in</button>
      </form>

      <div style="text-align:center;margin-top:24px;font-size:13px;color:#6b7280;">
        New parent?
        <a href="{{ url_for('auth.signup') }}" style="color:var(--green);font-weight:600;">Create an account</a>
      </div>
    </div>
  </div>

</div>
</body>
</html>

'@ | Set-Content -Path 'app\templates\auth\login.html' -Encoding UTF8

Write-Host ""
Write-Host "Done! Now run these commands:" -ForegroundColor Green
Write-Host "  flask --app run seed" -ForegroundColor Yellow
Write-Host "  python run.py" -ForegroundColor Yellow