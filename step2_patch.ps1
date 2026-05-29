# ================================================
#  Maria Kiddies School — Step 2 Patch
#  Run from inside your school_managment folder
# ================================================

Write-Host "Applying Step 2 (Dashboard + Login)..." -ForegroundColor Cyan

# Create new directories
New-Item -ItemType Directory -Force -Path "app/dashboard" | Out-Null
New-Item -ItemType Directory -Force -Path "app/static/css" | Out-Null
New-Item -ItemType Directory -Force -Path "app/templates/includes" | Out-Null
New-Item -ItemType Directory -Force -Path "app/templates/auth" | Out-Null
New-Item -ItemType Directory -Force -Path "app/templates/dashboard" | Out-Null
New-Item -ItemType Directory -Force -Path "app/templates/academic" | Out-Null
New-Item -ItemType Directory -Force -Path "app/templates/finance" | Out-Null
New-Item -ItemType Directory -Force -Path "app/templates/communication" | Out-Null

@'
from flask import Flask
from config import config
from app.extensions import db, migrate, login_manager


def create_app(config_name='default'):
    app = Flask(__name__)
    app.config.from_object(config[config_name])

    db.init_app(app)
    migrate.init_app(app, db)
    login_manager.init_app(app)

    from app.auth import auth as auth_bp
    app.register_blueprint(auth_bp, url_prefix='/auth')

    from app.dashboard import dashboard as dashboard_bp
    app.register_blueprint(dashboard_bp)

    from app.academic import academic as academic_bp
    app.register_blueprint(academic_bp, url_prefix='/academic')

    from app.finance import finance as finance_bp
    app.register_blueprint(finance_bp, url_prefix='/finance')

    from app.communication import communication as communication_bp
    app.register_blueprint(communication_bp, url_prefix='/communication')

    from app.admin import setup_admin
    setup_admin(app)

    from app.models import User
    @login_manager.user_loader
    def load_user(user_id):
        return User.query.get(int(user_id))

    from flask import redirect, url_for
    @app.route('/')
    def index():
        return redirect(url_for('auth.login'))

    return app

'@ | Set-Content -Path 'app\__init__.py' -Encoding UTF8

@'
from flask_wtf import FlaskForm
from wtforms import StringField, PasswordField
from wtforms.validators import DataRequired, Email

class LoginForm(FlaskForm):
    email    = StringField('Email',    validators=[DataRequired(), Email()])
    password = PasswordField('Password', validators=[DataRequired()])

'@ | Set-Content -Path 'app\auth\forms.py' -Encoding UTF8

@'
from flask import render_template, redirect, url_for, flash, request
from flask_login import login_user, logout_user, login_required
from app.auth import auth
from app.auth.forms import LoginForm
from app.models import User


@auth.route('/login', methods=['GET', 'POST'])
def login():
    form = LoginForm()
    if form.validate_on_submit():
        user = User.query.filter_by(email=form.email.data.lower()).first()
        if user and user.check_password(form.password.data):
            login_user(user)
            next_page = request.args.get('next')
            flash(f'Welcome back!', 'success')
            return redirect(next_page or url_for('dashboard.index'))
        flash('Invalid email or password.', 'danger')
    return render_template('auth/login.html', form=form)


@auth.route('/logout')
@login_required
def logout():
    logout_user()
    flash('You have been logged out.', 'info')
    return redirect(url_for('auth.login'))

'@ | Set-Content -Path 'app\auth\routes.py' -Encoding UTF8

@'
from flask import render_template
from flask_login import login_required
from app.academic import academic

@academic.route('/scores')
@login_required
def scores():
    return render_template('academic/placeholder.html', section='Scores & CA')

@academic.route('/assignments')
@login_required
def assignments():
    return render_template('academic/placeholder.html', section='Assignments')

'@ | Set-Content -Path 'app\academic\routes.py' -Encoding UTF8

@'
from flask import render_template
from flask_login import login_required
from app.finance import finance

@finance.route('/payments')
@login_required
def payments():
    return render_template('finance/placeholder.html', section='Fee Payments')

'@ | Set-Content -Path 'app\finance\routes.py' -Encoding UTF8

@'
from flask import render_template
from flask_login import login_required
from app.communication import communication

@communication.route('/announcements')
@login_required
def announcements():
    return render_template('communication/placeholder.html', section='Announcements')

@communication.route('/messages')
@login_required
def messages():
    return render_template('communication/placeholder.html', section='Messages')

'@ | Set-Content -Path 'app\communication\routes.py' -Encoding UTF8

@'
from flask import Blueprint
dashboard = Blueprint('dashboard', __name__)
from app.dashboard import routes  # noqa

'@ | Set-Content -Path 'app\dashboard\__init__.py' -Encoding UTF8

@'
from flask import render_template
from flask_login import login_required
from app.dashboard import dashboard
from app.models import Student, Teacher, Parent, FeePayment, Announcement, Message, ClassLevel
from app.extensions import db


@dashboard.route('/dashboard')
@login_required
def index():
    stats = {
        'students':        Student.query.count(),
        'active_students': Student.query.filter_by(is_active=True).count(),
        'teachers':        Teacher.query.filter_by(is_active=True).count(),
        'classes':         ClassLevel.query.count(),
        'fees_collected':  db.session.query(db.func.sum(FeePayment.amount_paid)).scalar() or 0,
        'announcements':   Announcement.query.filter_by(is_published=True).count(),
    }
    recent_students      = Student.query.order_by(Student.id.desc()).limit(5).all()
    recent_announcements = Announcement.query.filter_by(is_published=True).order_by(Announcement.created_at.desc()).limit(5).all()
    recent_payments      = FeePayment.query.order_by(FeePayment.payment_date.desc()).limit(5).all()
    recent_messages      = Message.query.order_by(Message.created_at.desc()).limit(5).all()

    return render_template('dashboard/index.html',
        stats=stats,
        recent_students=recent_students,
        recent_announcements=recent_announcements,
        recent_payments=recent_payments,
        recent_messages=recent_messages,
    )


@dashboard.route('/students')
@login_required
def students():
    students = Student.query.order_by(Student.last_name).all()
    return render_template('dashboard/students.html', students=students)


@dashboard.route('/teachers')
@login_required
def teachers():
    teachers = Teacher.query.filter_by(is_active=True).order_by(Teacher.last_name).all()
    return render_template('dashboard/teachers.html', teachers=teachers)


@dashboard.route('/parents')
@login_required
def parents():
    parents = Parent.query.order_by(Parent.last_name).all()
    return render_template('dashboard/parents.html', parents=parents)

'@ | Set-Content -Path 'app\dashboard\routes.py' -Encoding UTF8

@'
@import url('https://fonts.googleapis.com/css2?family=Plus+Jakarta+Sans:wght@400;500;600;700&family=Fraunces:ital,wght@0,700;1,400&display=swap');

:root {
  --green:       #1a6b3c;
  --green-light: #e8f5ee;
  --green-mid:   #2d8a52;
  --gold:        #c9902a;
  --gold-light:  #fdf3e1;
  --bg:          #f5f6fa;
  --white:       #ffffff;
  --sidebar-bg:  #0f3d24;
  --sidebar-w:   240px;
  --text:        #1a1f2e;
  --text-muted:  #6b7280;
  --border:      #e5e7eb;
  --radius:      12px;
  --shadow:      0 2px 12px rgba(0,0,0,0.07);
  --shadow-lg:   0 8px 32px rgba(0,0,0,0.12);
}

* { box-sizing: border-box; margin: 0; padding: 0; }

body {
  font-family: 'Plus Jakarta Sans', sans-serif;
  background: var(--bg);
  color: var(--text);
  font-size: 14px;
}

a { text-decoration: none; color: inherit; }

/* ── SIDEBAR ─────────────────────────────── */
.sidebar {
  position: fixed;
  top: 0; left: 0;
  width: var(--sidebar-w);
  height: 100vh;
  background: var(--sidebar-bg);
  display: flex;
  flex-direction: column;
  z-index: 100;
  overflow-y: auto;
}

.sidebar-logo {
  padding: 24px 20px 20px;
  border-bottom: 1px solid rgba(255,255,255,0.08);
}

.sidebar-logo .school-name {
  font-family: 'Fraunces', serif;
  font-size: 16px;
  color: #fff;
  line-height: 1.3;
}

.sidebar-logo .school-sub {
  font-size: 11px;
  color: rgba(255,255,255,0.45);
  margin-top: 3px;
  letter-spacing: 0.5px;
  text-transform: uppercase;
}

.sidebar-logo .logo-badge {
  width: 40px; height: 40px;
  background: var(--gold);
  border-radius: 10px;
  display: flex; align-items: center; justify-content: center;
  font-family: 'Fraunces', serif;
  font-size: 20px;
  color: #fff;
  margin-bottom: 10px;
}

.sidebar-nav { padding: 12px 0; flex: 1; }

.nav-section {
  font-size: 10px;
  text-transform: uppercase;
  letter-spacing: 1px;
  color: rgba(255,255,255,0.3);
  padding: 14px 20px 6px;
}

.nav-item {
  display: flex;
  align-items: center;
  gap: 10px;
  padding: 10px 20px;
  color: rgba(255,255,255,0.65);
  font-size: 13.5px;
  font-weight: 500;
  cursor: pointer;
  transition: all 0.18s;
  border-left: 3px solid transparent;
}

.nav-item:hover {
  color: #fff;
  background: rgba(255,255,255,0.07);
}

.nav-item.active {
  color: #fff;
  background: rgba(255,255,255,0.1);
  border-left-color: var(--gold);
}

.nav-item .icon {
  width: 18px; height: 18px;
  opacity: 0.8;
  flex-shrink: 0;
}

.sidebar-footer {
  padding: 16px 20px;
  border-top: 1px solid rgba(255,255,255,0.08);
}

.sidebar-user {
  display: flex;
  align-items: center;
  gap: 10px;
}

.sidebar-user .avatar {
  width: 32px; height: 32px;
  background: var(--gold);
  border-radius: 50%;
  display: flex; align-items: center; justify-content: center;
  font-weight: 700;
  font-size: 13px;
  color: #fff;
}

.sidebar-user .name { font-size: 13px; color: #fff; font-weight: 500; }
.sidebar-user .role { font-size: 11px; color: rgba(255,255,255,0.4); }

/* ── MAIN CONTENT ────────────────────────── */
.main {
  margin-left: var(--sidebar-w);
  min-height: 100vh;
  display: flex;
  flex-direction: column;
}

.topbar {
  background: var(--white);
  border-bottom: 1px solid var(--border);
  padding: 0 28px;
  height: 60px;
  display: flex;
  align-items: center;
  justify-content: space-between;
  position: sticky;
  top: 0;
  z-index: 50;
}

.topbar-title {
  font-size: 17px;
  font-weight: 600;
}

.topbar-right {
  display: flex;
  align-items: center;
  gap: 16px;
}

.topbar-date {
  font-size: 12.5px;
  color: var(--text-muted);
}

.page-content {
  padding: 28px;
  flex: 1;
}

/* ── STAT CARDS ──────────────────────────── */
.stats-grid {
  display: grid;
  grid-template-columns: repeat(4, 1fr);
  gap: 18px;
  margin-bottom: 28px;
}

.stat-card {
  background: var(--white);
  border-radius: var(--radius);
  padding: 22px;
  box-shadow: var(--shadow);
  display: flex;
  align-items: flex-start;
  justify-content: space-between;
  transition: transform 0.2s, box-shadow 0.2s;
}

.stat-card:hover {
  transform: translateY(-2px);
  box-shadow: var(--shadow-lg);
}

.stat-info .label {
  font-size: 12px;
  color: var(--text-muted);
  text-transform: uppercase;
  letter-spacing: 0.5px;
  margin-bottom: 8px;
}

.stat-info .value {
  font-size: 28px;
  font-weight: 700;
  font-family: 'Fraunces', serif;
  line-height: 1;
}

.stat-info .sub {
  font-size: 12px;
  color: var(--text-muted);
  margin-top: 6px;
}

.stat-icon {
  width: 44px; height: 44px;
  border-radius: 10px;
  display: flex; align-items: center; justify-content: center;
  font-size: 20px;
  flex-shrink: 0;
}

.stat-icon.green  { background: var(--green-light); }
.stat-icon.gold   { background: var(--gold-light); }
.stat-icon.blue   { background: #e8f0fe; }
.stat-icon.pink   { background: #fce8f3; }

/* ── PANELS ──────────────────────────────── */
.panels-grid {
  display: grid;
  grid-template-columns: 1fr 1fr;
  gap: 18px;
}

.panel {
  background: var(--white);
  border-radius: var(--radius);
  box-shadow: var(--shadow);
  overflow: hidden;
}

.panel-header {
  padding: 18px 22px 14px;
  border-bottom: 1px solid var(--border);
  display: flex;
  align-items: center;
  justify-content: space-between;
}

.panel-title {
  font-size: 14px;
  font-weight: 600;
}

.panel-link {
  font-size: 12px;
  color: var(--green);
  font-weight: 500;
}

.panel-body { padding: 8px 0; }

.panel-row {
  display: flex;
  align-items: center;
  justify-content: space-between;
  padding: 11px 22px;
  border-bottom: 1px solid #f3f4f6;
  transition: background 0.15s;
}

.panel-row:last-child { border-bottom: none; }
.panel-row:hover { background: #f9fafb; }

.panel-row .name { font-size: 13.5px; font-weight: 500; }
.panel-row .meta { font-size: 12px; color: var(--text-muted); margin-top: 2px; }

.badge {
  font-size: 11px;
  font-weight: 600;
  padding: 3px 9px;
  border-radius: 20px;
}

.badge-green { background: var(--green-light); color: var(--green); }
.badge-gold  { background: var(--gold-light);  color: var(--gold); }
.badge-red   { background: #fee2e2; color: #dc2626; }
.badge-blue  { background: #e8f0fe; color: #1a56db; }

/* ── EMPTY STATE ─────────────────────────── */
.empty {
  text-align: center;
  padding: 40px 20px;
  color: var(--text-muted);
  font-size: 13px;
}

/* ── LOGIN PAGE ──────────────────────────── */
.login-page {
  min-height: 100vh;
  display: flex;
  align-items: stretch;
}

.login-left {
  flex: 1;
  background: var(--sidebar-bg);
  display: flex;
  flex-direction: column;
  align-items: center;
  justify-content: center;
  padding: 60px;
  position: relative;
  overflow: hidden;
}

.login-left::before {
  content: '';
  position: absolute;
  width: 400px; height: 400px;
  border-radius: 50%;
  background: rgba(255,255,255,0.03);
  top: -100px; right: -100px;
}

.login-left::after {
  content: '';
  position: absolute;
  width: 300px; height: 300px;
  border-radius: 50%;
  background: rgba(255,255,255,0.03);
  bottom: -80px; left: -80px;
}

.login-left .big-badge {
  width: 72px; height: 72px;
  background: var(--gold);
  border-radius: 18px;
  display: flex; align-items: center; justify-content: center;
  font-family: 'Fraunces', serif;
  font-size: 36px;
  color: #fff;
  margin-bottom: 28px;
}

.login-left h1 {
  font-family: 'Fraunces', serif;
  font-size: 32px;
  color: #fff;
  text-align: center;
  line-height: 1.2;
  margin-bottom: 12px;
}

.login-left p {
  color: rgba(255,255,255,0.5);
  text-align: center;
  font-size: 14px;
  max-width: 280px;
}

.login-right {
  width: 480px;
  display: flex;
  align-items: center;
  justify-content: center;
  padding: 60px 56px;
  background: var(--white);
}

.login-form-wrap { width: 100%; }

.login-form-wrap h2 {
  font-size: 24px;
  font-weight: 700;
  margin-bottom: 6px;
}

.login-form-wrap .sub {
  color: var(--text-muted);
  font-size: 14px;
  margin-bottom: 36px;
}

.form-group { margin-bottom: 20px; }

.form-group label {
  display: block;
  font-size: 13px;
  font-weight: 600;
  margin-bottom: 7px;
  color: var(--text);
}

.form-group input {
  width: 100%;
  padding: 11px 14px;
  border: 1.5px solid var(--border);
  border-radius: 8px;
  font-size: 14px;
  font-family: inherit;
  transition: border-color 0.2s;
  outline: none;
  background: #fafafa;
}

.form-group input:focus {
  border-color: var(--green);
  background: #fff;
}

.btn {
  display: inline-flex;
  align-items: center;
  justify-content: center;
  gap: 8px;
  padding: 12px 24px;
  border-radius: 8px;
  font-size: 14px;
  font-weight: 600;
  font-family: inherit;
  cursor: pointer;
  border: none;
  transition: all 0.2s;
}

.btn-primary {
  background: var(--green);
  color: #fff;
  width: 100%;
}

.btn-primary:hover { background: var(--green-mid); }

.alert {
  padding: 12px 16px;
  border-radius: 8px;
  font-size: 13px;
  margin-bottom: 20px;
}

.alert-danger { background: #fee2e2; color: #dc2626; border: 1px solid #fecaca; }
.alert-success { background: var(--green-light); color: var(--green); border: 1px solid #a7f3d0; }
.alert-info { background: #e8f0fe; color: #1a56db; border: 1px solid #c7d7fb; }

/* ── QUICK ACTIONS ───────────────────────── */
.quick-actions {
  display: flex;
  gap: 12px;
  margin-bottom: 28px;
  flex-wrap: wrap;
}

.quick-btn {
  display: flex;
  align-items: center;
  gap: 8px;
  padding: 10px 18px;
  background: var(--white);
  border: 1.5px solid var(--border);
  border-radius: 8px;
  font-size: 13px;
  font-weight: 500;
  cursor: pointer;
  transition: all 0.18s;
  color: var(--text);
}

.quick-btn:hover {
  border-color: var(--green);
  color: var(--green);
  background: var(--green-light);
}

/* ── FLASH MESSAGES ──────────────────────── */
.flash-messages { margin-bottom: 20px; }

'@ | Set-Content -Path 'app\static\css\main.css' -Encoding UTF8

@'
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>{% block title %}Maria Kiddies School{% endblock %}</title>
  <link rel="preconnect" href="https://fonts.googleapis.com">
  <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
  <link href="https://fonts.googleapis.com/css2?family=Plus+Jakarta+Sans:wght@400;500;600;700&family=Fraunces:ital,wght@0,700;1,400&display=swap" rel="stylesheet">
  <link rel="stylesheet" href="{{ url_for('static', filename='css/main.css') }}">
  {% block extra_css %}{% endblock %}
</head>
<body>

{% block body %}
  {% include 'includes/sidebar.html' %}

  <div class="main">
    <header class="topbar">
      <div class="topbar-title">{% block page_title %}Dashboard{% endblock %}</div>
      <div class="topbar-right">
        <span class="topbar-date" id="live-date"></span>
        <a href="{{ url_for('auth.logout') }}" style="font-size:13px;color:#6b7280;font-weight:500;">Logout</a>
      </div>
    </header>

    <div class="page-content">
      {% with messages = get_flashed_messages(with_categories=true) %}
        {% if messages %}
          <div class="flash-messages">
            {% for category, message in messages %}
              <div class="alert alert-{{ category }}">{{ message }}</div>
            {% endfor %}
          </div>
        {% endif %}
      {% endwith %}

      {% block content %}{% endblock %}
    </div>
  </div>
{% endblock %}

<script>
  const d = new Date();
  document.getElementById('live-date').textContent = d.toLocaleDateString('en-NG', {weekday:'long', year:'numeric', month:'long', day:'numeric'});
</script>
{% block extra_js %}{% endblock %}
</body>
</html>

'@ | Set-Content -Path 'app\templates\base.html' -Encoding UTF8

@'
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>Login — Maria Kiddies School</title>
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
    <p>Nurturing Minds, Building Futures — since day one.</p>
  </div>

  <div class="login-right">
    <div class="login-form-wrap">
      <h2>Welcome back 👋</h2>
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
          <label for="email">Email address</label>
          {{ form.email(id='email', placeholder='you@mariakiddies.com') }}
          {% if form.email.errors %}
            <div style="color:#dc2626;font-size:12px;margin-top:4px;">{{ form.email.errors[0] }}</div>
          {% endif %}
        </div>

        <div class="form-group">
          <label for="password">Password</label>
          {{ form.password(id='password', placeholder='••••••••') }}
          {% if form.password.errors %}
            <div style="color:#dc2626;font-size:12px;margin-top:4px;">{{ form.password.errors[0] }}</div>
          {% endif %}
        </div>

        <button type="submit" class="btn btn-primary">Sign in</button>
      </form>
    </div>
  </div>

</div>
</body>
</html>

'@ | Set-Content -Path 'app\templates\auth\login.html' -Encoding UTF8

@'
{% extends 'base.html' %}
{% block title %}Dashboard — Maria Kiddies School{% endblock %}
{% block page_title %}Dashboard{% endblock %}

{% block content %}

<!-- Quick Actions -->
<div class="quick-actions">
  <a href="{{ url_for('dashboard.students') }}" class="quick-btn">
    <svg width="15" height="15" fill="none" stroke="currentColor" viewBox="0 0 24 24"><path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M12 6v6m0 0v6m0-6h6m-6 0H6"/></svg>
    Add Student
  </a>
  <a href="{{ url_for('academic.scores') }}" class="quick-btn">
    <svg width="15" height="15" fill="none" stroke="currentColor" viewBox="0 0 24 24"><path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M12 6v6m0 0v6m0-6h6m-6 0H6"/></svg>
    Enter Scores
  </a>
  <a href="{{ url_for('finance.payments') }}" class="quick-btn">
    <svg width="15" height="15" fill="none" stroke="currentColor" viewBox="0 0 24 24"><path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M12 6v6m0 0v6m0-6h6m-6 0H6"/></svg>
    Record Payment
  </a>
  <a href="{{ url_for('communication.announcements') }}" class="quick-btn">
    <svg width="15" height="15" fill="none" stroke="currentColor" viewBox="0 0 24 24"><path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M12 6v6m0 0v6m0-6h6m-6 0H6"/></svg>
    Post Announcement
  </a>
</div>

<!-- Stat Cards -->
<div class="stats-grid">
  <div class="stat-card">
    <div class="stat-info">
      <div class="label">Total Students</div>
      <div class="value">{{ stats.students }}</div>
      <div class="sub">{{ stats.active_students }} active</div>
    </div>
    <div class="stat-icon green">🎓</div>
  </div>
  <div class="stat-card">
    <div class="stat-info">
      <div class="label">Teachers</div>
      <div class="value">{{ stats.teachers }}</div>
      <div class="sub">{{ stats.classes }} classes</div>
    </div>
    <div class="stat-icon gold">👩‍🏫</div>
  </div>
  <div class="stat-card">
    <div class="stat-info">
      <div class="label">Fees Collected</div>
      <div class="value">₦{{ "{:,.0f}".format(stats.fees_collected) }}</div>
      <div class="sub">This term</div>
    </div>
    <div class="stat-icon blue">💰</div>
  </div>
  <div class="stat-card">
    <div class="stat-info">
      <div class="label">Announcements</div>
      <div class="value">{{ stats.announcements }}</div>
      <div class="sub">Published</div>
    </div>
    <div class="stat-icon pink">📢</div>
  </div>
</div>

<!-- Panels -->
<div class="panels-grid">

  <!-- Recent Students -->
  <div class="panel">
    <div class="panel-header">
      <span class="panel-title">Recent Students</span>
      <a href="{{ url_for('dashboard.students') }}" class="panel-link">View all →</a>
    </div>
    <div class="panel-body">
      {% if recent_students %}
        {% for s in recent_students %}
        <div class="panel-row">
          <div>
            <div class="name">{{ s.full_name }}</div>
            <div class="meta">{{ s.class_level.name if s.class_level else '—' }} · {{ s.admission_number }}</div>
          </div>
          <span class="badge badge-green">Active</span>
        </div>
        {% endfor %}
      {% else %}
        <div class="empty">No students yet. <a href="{{ url_for('dashboard.students') }}" style="color:var(--green)">Add one →</a></div>
      {% endif %}
    </div>
  </div>

  <!-- Recent Announcements -->
  <div class="panel">
    <div class="panel-header">
      <span class="panel-title">Recent Announcements</span>
      <a href="{{ url_for('communication.announcements') }}" class="panel-link">View all →</a>
    </div>
    <div class="panel-body">
      {% if recent_announcements %}
        {% for a in recent_announcements %}
        <div class="panel-row">
          <div>
            <div class="name">{{ a.title }}</div>
            <div class="meta">{{ a.created_at.strftime('%d %b %Y') }} {% if a.class_level %} · {{ a.class_level.name }}{% else %} · All classes{% endif %}</div>
          </div>
          <span class="badge badge-blue">Published</span>
        </div>
        {% endfor %}
      {% else %}
        <div class="empty">No announcements yet.</div>
      {% endif %}
    </div>
  </div>

  <!-- Outstanding Fees -->
  <div class="panel">
    <div class="panel-header">
      <span class="panel-title">Recent Payments</span>
      <a href="{{ url_for('finance.payments') }}" class="panel-link">View all →</a>
    </div>
    <div class="panel-body">
      {% if recent_payments %}
        {% for p in recent_payments %}
        <div class="panel-row">
          <div>
            <div class="name">{{ p.student.full_name }}</div>
            <div class="meta">{{ p.fee_item.name }} · {{ p.payment_date.strftime('%d %b') }}</div>
          </div>
          <span class="badge badge-green">₦{{ "{:,.0f}".format(p.amount_paid) }}</span>
        </div>
        {% endfor %}
      {% else %}
        <div class="empty">No payments recorded yet.</div>
      {% endif %}
    </div>
  </div>

  <!-- Recent Messages -->
  <div class="panel">
    <div class="panel-header">
      <span class="panel-title">Parent Messages</span>
      <a href="{{ url_for('communication.messages') }}" class="panel-link">View all →</a>
    </div>
    <div class="panel-body">
      {% if recent_messages %}
        {% for m in recent_messages %}
        <div class="panel-row">
          <div>
            <div class="name">{{ m.parent.full_name }}</div>
            <div class="meta">{{ m.subject or 'No subject' }} · {{ m.created_at.strftime('%d %b') }}</div>
          </div>
          {% if m.is_read %}
            <span class="badge badge-blue">Read</span>
          {% else %}
            <span class="badge badge-gold">New</span>
          {% endif %}
        </div>
        {% endfor %}
      {% else %}
        <div class="empty">No messages yet.</div>
      {% endif %}
    </div>
  </div>

</div>
{% endblock %}

'@ | Set-Content -Path 'app\templates\dashboard\index.html' -Encoding UTF8

@'
{% extends 'base.html' %}
{% block title %}Students — Maria Kiddies School{% endblock %}
{% block page_title %}Students{% endblock %}
{% block content %}
<div class="panel">
  <div class="panel-header">
    <span class="panel-title">All Students</span>
  </div>
  <div class="panel-body">
    <div class="empty" style="padding:60px">Full management coming in a later step.</div>
  </div>
</div>
{% endblock %}

'@ | Set-Content -Path 'app\templates\dashboard\students.html' -Encoding UTF8

@'
{% extends 'base.html' %}
{% block title %}Teachers — Maria Kiddies School{% endblock %}
{% block page_title %}Teachers{% endblock %}
{% block content %}
<div class="panel">
  <div class="panel-header">
    <span class="panel-title">All Teachers</span>
  </div>
  <div class="panel-body">
    <div class="empty" style="padding:60px">Full management coming in a later step.</div>
  </div>
</div>
{% endblock %}

'@ | Set-Content -Path 'app\templates\dashboard\teachers.html' -Encoding UTF8

@'
{% extends 'base.html' %}
{% block title %}Parents — Maria Kiddies School{% endblock %}
{% block page_title %}Parents{% endblock %}
{% block content %}
<div class="panel">
  <div class="panel-header">
    <span class="panel-title">All Parents</span>
  </div>
  <div class="panel-body">
    <div class="empty" style="padding:60px">Full management coming in a later step.</div>
  </div>
</div>
{% endblock %}

'@ | Set-Content -Path 'app\templates\dashboard\parents.html' -Encoding UTF8

@'
<aside class="sidebar">
  <div class="sidebar-logo">
    <div class="logo-badge">M</div>
    <div class="school-name">Maria Kiddies School</div>
    <div class="school-sub">Management System</div>
  </div>

  <nav class="sidebar-nav">
    <div class="nav-section">Main</div>
    <a href="{{ url_for('dashboard.index') }}" class="nav-item {% if request.endpoint == 'dashboard.index' %}active{% endif %}">
      <svg class="icon" fill="none" stroke="currentColor" viewBox="0 0 24 24"><path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M3 12l2-2m0 0l7-7 7 7M5 10v10a1 1 0 001 1h3m10-11l2 2m-2-2v10a1 1 0 01-1 1h-3m-6 0a1 1 0 001-1v-4a1 1 0 011-1h2a1 1 0 011 1v4a1 1 0 001 1m-6 0h6"/></svg>
      Dashboard
    </a>

    <div class="nav-section">People</div>
    <a href="{{ url_for('dashboard.students') }}" class="nav-item {% if request.endpoint == 'dashboard.students' %}active{% endif %}">
      <svg class="icon" fill="none" stroke="currentColor" viewBox="0 0 24 24"><path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M17 20h5v-2a3 3 0 00-5.356-1.857M17 20H7m10 0v-2c0-.656-.126-1.283-.356-1.857M7 20H2v-2a3 3 0 015.356-1.857M7 20v-2c0-.656.126-1.283.356-1.857m0 0a5.002 5.002 0 019.288 0M15 7a3 3 0 11-6 0 3 3 0 016 0z"/></svg>
      Students
    </a>
    <a href="{{ url_for('dashboard.teachers') }}" class="nav-item {% if request.endpoint == 'dashboard.teachers' %}active{% endif %}">
      <svg class="icon" fill="none" stroke="currentColor" viewBox="0 0 24 24"><path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M16 7a4 4 0 11-8 0 4 4 0 018 0zM12 14a7 7 0 00-7 7h14a7 7 0 00-7-7z"/></svg>
      Teachers
    </a>
    <a href="{{ url_for('dashboard.parents') }}" class="nav-item {% if request.endpoint == 'dashboard.parents' %}active{% endif %}">
      <svg class="icon" fill="none" stroke="currentColor" viewBox="0 0 24 24"><path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M12 4.354a4 4 0 110 5.292M15 21H3v-1a6 6 0 0112 0v1zm0 0h6v-1a6 6 0 00-9-5.197M13 7a4 4 0 11-8 0 4 4 0 018 0z"/></svg>
      Parents
    </a>

    <div class="nav-section">Academics</div>
    <a href="{{ url_for('academic.scores') }}" class="nav-item {% if 'academic' in request.endpoint %}active{% endif %}">
      <svg class="icon" fill="none" stroke="currentColor" viewBox="0 0 24 24"><path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M9 5H7a2 2 0 00-2 2v12a2 2 0 002 2h10a2 2 0 002-2V7a2 2 0 00-2-2h-2M9 5a2 2 0 002 2h2a2 2 0 002-2M9 5a2 2 0 012-2h2a2 2 0 012 2m-3 7h3m-3 4h3m-6-4h.01M9 16h.01"/></svg>
      Scores & CA
    </a>
    <a href="{{ url_for('academic.assignments') }}" class="nav-item">
      <svg class="icon" fill="none" stroke="currentColor" viewBox="0 0 24 24"><path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M12 6.253v13m0-13C10.832 5.477 9.246 5 7.5 5S4.168 5.477 3 6.253v13C4.168 18.477 5.754 18 7.5 18s3.332.477 4.5 1.253m0-13C13.168 5.477 14.754 5 16.5 5c1.747 0 3.332.477 4.5 1.253v13C19.832 18.477 18.247 18 16.5 18c-1.746 0-3.332.477-4.5 1.253"/></svg>
      Assignments
    </a>

    <div class="nav-section">Finance</div>
    <a href="{{ url_for('finance.payments') }}" class="nav-item {% if 'finance' in request.endpoint %}active{% endif %}">
      <svg class="icon" fill="none" stroke="currentColor" viewBox="0 0 24 24"><path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M17 9V7a2 2 0 00-2-2H5a2 2 0 00-2 2v6a2 2 0 002 2h2m2 4h10a2 2 0 002-2v-6a2 2 0 00-2-2H9a2 2 0 00-2 2v6a2 2 0 002 2zm7-5a2 2 0 11-4 0 2 2 0 014 0z"/></svg>
      Fee Payments
    </a>

    <div class="nav-section">Communication</div>
    <a href="{{ url_for('communication.announcements') }}" class="nav-item {% if 'communication' in request.endpoint %}active{% endif %}">
      <svg class="icon" fill="none" stroke="currentColor" viewBox="0 0 24 24"><path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M11 5.882V19.24a1.76 1.76 0 01-3.417.592l-2.147-6.15M18 13a3 3 0 100-6M5.436 13.683A4.001 4.001 0 017 6h1.832c4.1 0 7.625-1.234 9.168-3v14c-1.543-1.766-5.067-3-9.168-3H7a3.988 3.988 0 01-1.564-.317z"/></svg>
      Announcements
    </a>
    <a href="{{ url_for('communication.messages') }}" class="nav-item">
      <svg class="icon" fill="none" stroke="currentColor" viewBox="0 0 24 24"><path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M8 10h.01M12 10h.01M16 10h.01M9 16H5a2 2 0 01-2-2V6a2 2 0 012-2h14a2 2 0 012 2v8a2 2 0 01-2 2h-5l-5 5v-5z"/></svg>
      Messages
    </a>
  </nav>

  <div class="sidebar-footer">
    <div class="sidebar-user">
      <div class="avatar">{{ current_user.email[0].upper() }}</div>
      <div>
        <div class="name">{{ current_user.email.split(' @')[0].title() }}</div>
        <div class="role">{{ current_user.role.title() }}</div>
      </div>
    </div>
  </div>
</aside>

'@ | Set-Content -Path 'app\templates\includes\sidebar.html' -Encoding UTF8

@'
{% extends 'base.html' %}
{% block page_title %}{{ section }}{% endblock %}
{% block content %}
<div class="panel">
  <div class="panel-header"><span class="panel-title">{{ section }}</span></div>
  <div class="panel-body">
    <div class="empty" style="padding:60px">⚙️ Coming in the next step!</div>
  </div>
</div>
{% endblock %}

'@ | Set-Content -Path 'app\templates\academic\placeholder.html' -Encoding UTF8

@'
{% extends 'base.html' %}
{% block page_title %}{{ section }}{% endblock %}
{% block content %}
<div class="panel">
  <div class="panel-header"><span class="panel-title">{{ section }}</span></div>
  <div class="panel-body">
    <div class="empty" style="padding:60px">⚙️ Coming in the next step!</div>
  </div>
</div>
{% endblock %}

'@ | Set-Content -Path 'app\templates\finance\placeholder.html' -Encoding UTF8

@'
{% extends 'base.html' %}
{% block page_title %}{{ section }}{% endblock %}
{% block content %}
<div class="panel">
  <div class="panel-header"><span class="panel-title">{{ section }}</span></div>
  <div class="panel-body">
    <div class="empty" style="padding:60px">⚙️ Coming in the next step!</div>
  </div>
</div>
{% endblock %}

'@ | Set-Content -Path 'app\templates\communication\placeholder.html' -Encoding UTF8

Write-Host ""
Write-Host "Step 2 applied!" -ForegroundColor Green
Write-Host "Restart the server: python run.py" -ForegroundColor Yellow
Write-Host "Then visit: http://127.0.0.1:5000" -ForegroundColor Cyan
Write-Host "Login: admin@mariakiddies.com / admin123" -ForegroundColor Cyan