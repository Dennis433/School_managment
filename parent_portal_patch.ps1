# ================================================
#  Maria Kiddies School - Parent Portal Patch
#  Run from inside your school_managment folder
# ================================================

Write-Host "Adding Parent Portal..." -ForegroundColor Cyan
New-Item -ItemType Directory -Force -Path "app/parent" | Out-Null
New-Item -ItemType Directory -Force -Path "app/templates/parent" | Out-Null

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

    from app.parent import parent_portal as parent_bp
    app.register_blueprint(parent_bp)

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
from flask import render_template, redirect, url_for, flash, request
from flask_login import login_user, logout_user, login_required
from app.auth import auth
from app.auth.forms import LoginForm
from app.models import User


@auth.route('/login', methods=['GET', 'POST'])
def login():
    form = LoginForm()
    if form.validate_on_submit():
        email = form.email.data.strip().lower()
        user = User.query.filter_by(email=email).first()
        if not user:
            user = User.query.filter(User.email.ilike(email)).first()
        if user and user.check_password(form.password.data) and user.is_active:
            login_user(user)
            next_page = request.args.get('next')
            flash('Welcome back!', 'success')
            if next_page:
                return redirect(next_page)
            # Redirect based on role
            if user.role == 'parent':
                return redirect(url_for('parent_portal.index'))
            return redirect(url_for('dashboard.index'))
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
from flask import Blueprint
parent_portal = Blueprint('parent_portal', __name__)
from app.parent import routes  # noqa

'@ | Set-Content -Path 'app\parent\__init__.py' -Encoding UTF8

@'
from flask import render_template, redirect, url_for, flash, request
from flask_login import login_required, current_user
from app.parent import parent_portal
from app.models import Student, Score, Assignment, AssignmentSubmission, Announcement, Message, Term
from app.extensions import db
from functools import wraps


def parent_required(f):
    @wraps(f)
    def decorated(*args, **kwargs):
        if not current_user.is_authenticated:
            return redirect(url_for('auth.login'))
        if current_user.role not in ('parent', 'admin'):
            flash('Access denied.', 'danger')
            return redirect(url_for('auth.login'))
        return f(*args, **kwargs)
    return decorated


@parent_portal.route('/parent')
@login_required
@parent_required
def index():
    parent = current_user.parent_profile
    if not parent:
        return render_template('parent/no_profile.html')

    children = parent.children.filter_by(is_active=True).all()
    # default to first child
    selected_id = request.args.get('child_id', type=int)
    if selected_id:
        child = Student.query.get(selected_id)
    else:
        child = children[0] if children else None

    current_term = Term.query.filter_by(is_current=True).first()

    scores = []
    assignments = []
    if child and current_term:
        scores = Score.query.filter_by(
            student_id=child.id,
            term_id=current_term.id
        ).all()
        assignments = AssignmentSubmission.query.join(Assignment).filter(
            AssignmentSubmission.student_id == child.id,
            Assignment.term_id == current_term.id
        ).order_by(Assignment.due_date.desc()).all()

    announcements = Announcement.query.filter_by(is_published=True)\
        .order_by(Announcement.created_at.desc()).limit(5).all()

    messages = Message.query.filter_by(parent_id=parent.id)\
        .order_by(Message.created_at.desc()).limit(10).all()

    return render_template('parent/index.html',
        parent=parent,
        children=children,
        child=child,
        current_term=current_term,
        scores=scores,
        assignments=assignments,
        announcements=announcements,
        messages=messages,
    )


@parent_portal.route('/parent/message', methods=['POST'])
@login_required
@parent_required
def send_message():
    parent = current_user.parent_profile
    if not parent:
        flash('No parent profile found.', 'danger')
        return redirect(url_for('parent_portal.index'))

    subject = request.form.get('subject', '').strip()
    body    = request.form.get('body', '').strip()

    if not body:
        flash('Message cannot be empty.', 'danger')
        return redirect(url_for('parent_portal.index'))

    msg = Message(
        parent_id=parent.id,
        subject=subject,
        body=body,
        sender_role='parent',
        is_read=False,
    )
    db.session.add(msg)
    db.session.commit()
    flash('Message sent to school!', 'success')
    return redirect(url_for('parent_portal.index'))

'@ | Set-Content -Path 'app\parent\routes.py' -Encoding UTF8

@'
/* ── PARENT PORTAL STYLES ──────────────────── */
.parent-body { background: #f0f4f8; }

.parent-header {
  background: var(--sidebar-bg);
  padding: 0 32px;
  height: 64px;
  display: flex;
  align-items: center;
  justify-content: space-between;
  position: sticky;
  top: 0;
  z-index: 100;
  box-shadow: 0 2px 12px rgba(0,0,0,0.15);
}

.parent-header-left { display: flex; align-items: center; gap: 14px; }

.p-logo {
  width: 40px; height: 40px;
  background: var(--gold);
  border-radius: 10px;
  display: flex; align-items: center; justify-content: center;
  font-family: 'Fraunces', serif;
  font-size: 20px;
  color: #fff;
  font-weight: 700;
}

.p-school {
  font-family: 'Fraunces', serif;
  font-size: 15px;
  color: #fff;
  font-weight: 700;
}

.p-portal {
  font-size: 11px;
  color: rgba(255,255,255,0.45);
  text-transform: uppercase;
  letter-spacing: 0.5px;
}

.parent-header-right { display: flex; align-items: center; gap: 20px; }
.p-welcome { font-size: 13px; color: rgba(255,255,255,0.7); }
.p-logout {
  font-size: 13px;
  color: rgba(255,255,255,0.6);
  font-weight: 500;
  padding: 6px 14px;
  border: 1px solid rgba(255,255,255,0.2);
  border-radius: 6px;
  transition: all 0.2s;
}
.p-logout:hover { color: #fff; border-color: rgba(255,255,255,0.5); }

.parent-wrap {
  max-width: 1100px;
  margin: 0 auto;
  padding: 28px 20px;
}

/* ── CHILD SELECTOR ─────────────────────────── */
.child-selector {
  display: flex;
  gap: 12px;
  margin-bottom: 24px;
  flex-wrap: wrap;
}

.child-tab {
  display: flex;
  align-items: center;
  gap: 10px;
  padding: 12px 20px;
  background: var(--white);
  border: 2px solid var(--border);
  border-radius: 10px;
  cursor: pointer;
  text-decoration: none;
  transition: all 0.18s;
}

.child-tab.active {
  border-color: var(--green);
  background: var(--green-light);
}

.child-tab .c-avatar {
  width: 36px; height: 36px;
  background: var(--green);
  border-radius: 50%;
  display: flex; align-items: center; justify-content: center;
  color: #fff;
  font-weight: 700;
  font-size: 14px;
}

.child-tab.active .c-avatar { background: var(--green); }

.child-tab .c-name { font-size: 13.5px; font-weight: 600; color: var(--text); }
.child-tab .c-class { font-size: 12px; color: var(--text-muted); }

/* ── CHILD INFO BAR ─────────────────────────── */
.child-info-bar {
  background: var(--white);
  border-radius: var(--radius);
  padding: 20px 24px;
  margin-bottom: 22px;
  display: flex;
  align-items: center;
  gap: 24px;
  box-shadow: var(--shadow);
  flex-wrap: wrap;
}

.child-big-avatar {
  width: 56px; height: 56px;
  background: var(--green);
  border-radius: 14px;
  display: flex; align-items: center; justify-content: center;
  color: #fff;
  font-family: 'Fraunces', serif;
  font-size: 22px;
  font-weight: 700;
  flex-shrink: 0;
}

.child-details .child-name {
  font-size: 18px;
  font-weight: 700;
  font-family: 'Fraunces', serif;
}

.child-details .child-meta {
  font-size: 13px;
  color: var(--text-muted);
  margin-top: 3px;
}

.child-stats {
  display: flex;
  gap: 28px;
  margin-left: auto;
  flex-wrap: wrap;
}

.child-stat .cs-label {
  font-size: 11px;
  color: var(--text-muted);
  text-transform: uppercase;
  letter-spacing: 0.5px;
}

.child-stat .cs-value {
  font-size: 20px;
  font-weight: 700;
  font-family: 'Fraunces', serif;
  color: var(--green);
}

/* ── TABS ───────────────────────────────────── */
.portal-tabs {
  display: flex;
  gap: 4px;
  border-bottom: 2px solid var(--border);
  margin-bottom: 22px;
}

.portal-tab {
  padding: 10px 20px;
  font-size: 13.5px;
  font-weight: 500;
  color: var(--text-muted);
  cursor: pointer;
  border-bottom: 2px solid transparent;
  margin-bottom: -2px;
  transition: all 0.18s;
  text-decoration: none;
}

.portal-tab.active {
  color: var(--green);
  border-bottom-color: var(--green);
  font-weight: 600;
}

/* ── SCORES TABLE ───────────────────────────── */
.scores-table {
  width: 100%;
  border-collapse: collapse;
  font-size: 13.5px;
}

.scores-table th {
  text-align: left;
  padding: 10px 16px;
  font-size: 11px;
  text-transform: uppercase;
  letter-spacing: 0.5px;
  color: var(--text-muted);
  border-bottom: 2px solid var(--border);
  background: #fafafa;
}

.scores-table td {
  padding: 13px 16px;
  border-bottom: 1px solid #f3f4f6;
  vertical-align: middle;
}

.scores-table tr:hover td { background: #f9fafb; }
.scores-table tr:last-child td { border-bottom: none; }

.grade-pill {
  display: inline-block;
  width: 28px; height: 28px;
  border-radius: 50%;
  text-align: center;
  line-height: 28px;
  font-size: 12px;
  font-weight: 700;
}

.grade-A { background: #dcfce7; color: #16a34a; }
.grade-B { background: #dbeafe; color: #1d4ed8; }
.grade-C { background: #fef9c3; color: #a16207; }
.grade-D { background: #ffedd5; color: #c2410c; }
.grade-F { background: #fee2e2; color: #dc2626; }

.score-bar-wrap {
  width: 80px;
  height: 6px;
  background: #e5e7eb;
  border-radius: 3px;
  overflow: hidden;
  display: inline-block;
  vertical-align: middle;
  margin-left: 8px;
}

.score-bar {
  height: 100%;
  border-radius: 3px;
  background: var(--green);
  transition: width 0.5s;
}

/* ── ASSIGNMENT CARDS ───────────────────────── */
.assignment-list { display: flex; flex-direction: column; gap: 10px; }

.assignment-card {
  background: #fafafa;
  border: 1px solid var(--border);
  border-radius: 10px;
  padding: 14px 18px;
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 16px;
  flex-wrap: wrap;
}

.assignment-card .a-title { font-size: 14px; font-weight: 600; }
.assignment-card .a-meta { font-size: 12px; color: var(--text-muted); margin-top: 3px; }
.assignment-card .a-score { font-size: 15px; font-weight: 700; color: var(--green); }

.status-pill {
  font-size: 11.5px;
  font-weight: 600;
  padding: 4px 12px;
  border-radius: 20px;
}

.status-submitted { background: #dbeafe; color: #1d4ed8; }
.status-graded    { background: #dcfce7; color: #16a34a; }
.status-pending   { background: #fef9c3; color: #a16207; }
.status-missing   { background: #fee2e2; color: #dc2626; }

/* ── MESSAGE BOX ────────────────────────────── */
.message-form {
  background: var(--white);
  border-radius: var(--radius);
  padding: 22px;
  box-shadow: var(--shadow);
  margin-bottom: 20px;
}

.message-form h3 {
  font-size: 15px;
  font-weight: 600;
  margin-bottom: 16px;
}

.message-form input,
.message-form textarea {
  width: 100%;
  padding: 10px 14px;
  border: 1.5px solid var(--border);
  border-radius: 8px;
  font-size: 14px;
  font-family: inherit;
  outline: none;
  margin-bottom: 12px;
  transition: border-color 0.2s;
  background: #fafafa;
}

.message-form input:focus,
.message-form textarea:focus {
  border-color: var(--green);
  background: #fff;
}

.message-form textarea { resize: vertical; min-height: 100px; }

.message-thread { display: flex; flex-direction: column; gap: 10px; }

.msg-bubble {
  padding: 13px 16px;
  border-radius: 10px;
  max-width: 85%;
  font-size: 13.5px;
}

.msg-bubble.from-parent {
  background: var(--green-light);
  align-self: flex-end;
  border-bottom-right-radius: 3px;
}

.msg-bubble.from-school {
  background: var(--white);
  border: 1px solid var(--border);
  align-self: flex-start;
  border-bottom-left-radius: 3px;
}

.msg-bubble .msg-meta {
  font-size: 11px;
  color: var(--text-muted);
  margin-top: 5px;
}

/* ── NO PROFILE ─────────────────────────────── */
.no-profile {
  text-align: center;
  padding: 80px 20px;
  background: var(--white);
  border-radius: var(--radius);
  box-shadow: var(--shadow);
}

.no-profile h2 { font-size: 22px; font-weight: 700; margin-bottom: 10px; }
.no-profile p  { color: var(--text-muted); font-size: 14px; }

'@ | Set-Content -Path 'app\static\css\parent.css' -Encoding UTF8

@'
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>{% block title %}Parent Portal — Maria Kiddies School{% endblock %}</title>
  <link rel="preconnect" href="https://fonts.googleapis.com">
  <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
  <link href="https://fonts.googleapis.com/css2?family=Plus+Jakarta+Sans:wght@400;500;600;700&family=Fraunces:ital,wght@0,700;1,400&display=swap" rel="stylesheet">
  <link rel="stylesheet" href="{{ url_for('static', filename='css/main.css') }}">
  <link rel="stylesheet" href="{{ url_for('static', filename='css/parent.css') }}">
</head>
<body class="parent-body">

<header class="parent-header">
  <div class="parent-header-left">
    <div class="p-logo">M</div>
    <div>
      <div class="p-school">Maria Kiddies School</div>
      <div class="p-portal">Parent Portal</div>
    </div>
  </div>
  <div class="parent-header-right">
    <span class="p-welcome">Hello, {{ current_user.parent_profile.first_name if current_user.parent_profile else 'Parent' }}</span>
    <a href="{{ url_for('auth.logout') }}" class="p-logout">Logout</a>
  </div>
</header>

<div class="parent-wrap">
  {% with messages = get_flashed_messages(with_categories=true) %}
    {% if messages %}
      <div style="margin-bottom:16px;">
        {% for category, message in messages %}
          <div class="alert alert-{{ category }}">{{ message }}</div>
        {% endfor %}
      </div>
    {% endif %}
  {% endwith %}
  {% block content %}{% endblock %}
</div>

</body>
</html>

'@ | Set-Content -Path 'app\templates\parent\base.html' -Encoding UTF8

@'
{% extends 'parent/base.html' %}
{% block title %}My Child's Progress — Maria Kiddies School{% endblock %}

{% block content %}

{% if not child %}
  <div class="no-profile">
    <h2>No children linked to your account</h2>
    <p>Please contact the school to have your child linked to your parent account.</p>
  </div>
{% else %}

<!-- Child selector tabs (if multiple children) -->
{% if children|length > 1 %}
<div class="child-selector">
  {% for c in children %}
  <a href="{{ url_for('parent_portal.index', child_id=c.id) }}"
     class="child-tab {% if c.id == child.id %}active{% endif %}">
    <div class="c-avatar">{{ c.first_name[0] }}</div>
    <div>
      <div class="c-name">{{ c.first_name }}</div>
      <div class="c-class">{{ c.class_level.name if c.class_level else '-' }}</div>
    </div>
  </a>
  {% endfor %}
</div>
{% endif %}

<!-- Child info bar -->
<div class="child-info-bar">
  <div class="child-big-avatar">{{ child.first_name[0] }}</div>
  <div class="child-details">
    <div class="child-name">{{ child.full_name }}</div>
    <div class="child-meta">
      {{ child.class_level.name if child.class_level else 'No class assigned' }}
      &nbsp;&middot;&nbsp; Adm. No: {{ child.admission_number }}
      {% if current_term %}&nbsp;&middot;&nbsp; {{ current_term.name }} &mdash; {{ current_term.session.name }}{% endif %}
    </div>
  </div>
  <div class="child-stats">
    <div class="child-stat">
      <div class="cs-label">Subjects</div>
      <div class="cs-value">{{ scores|length }}</div>
    </div>
    <div class="child-stat">
      <div class="cs-label">Avg Score</div>
      <div class="cs-value">
        {% if scores %}
          {{ "%.0f"|format(scores|map(attribute='total')|sum / scores|length) }}%
        {% else %}—{% endif %}
      </div>
    </div>
    <div class="child-stat">
      <div class="cs-label">Assignments</div>
      <div class="cs-value">{{ assignments|length }}</div>
    </div>
  </div>
</div>

<!-- Section tabs -->
<div class="portal-tabs">
  <a href="#scores"      class="portal-tab active" onclick="showTab('scores', this)">Scores &amp; CA</a>
  <a href="#assignments" class="portal-tab"        onclick="showTab('assignments', this)">Assignments</a>
  <a href="#notices"     class="portal-tab"        onclick="showTab('notices', this)">Notices</a>
  <a href="#messages"    class="portal-tab"        onclick="showTab('messages', this)">Messages</a>
</div>

<!-- SCORES TAB -->
<div id="scores" class="tab-content panel">
  <div class="panel-header">
    <span class="panel-title">Scores &amp; Continuous Assessment</span>
    {% if current_term %}<span style="font-size:12px;color:var(--text-muted);">{{ current_term.name }}</span>{% endif %}
  </div>
  {% if scores %}
  <div style="overflow-x:auto;">
    <table class="scores-table">
      <thead>
        <tr>
          <th>Subject</th>
          <th>CA 1</th>
          <th>CA 2</th>
          <th>CA 3</th>
          <th>CA Total</th>
          <th>Exam</th>
          <th>Total</th>
          <th>Grade</th>
          <th>Remark</th>
        </tr>
      </thead>
      <tbody>
        {% for s in scores %}
        <tr>
          <td><strong>{{ s.subject.name }}</strong></td>
          <td>{{ s.ca1 or '-' }}</td>
          <td>{{ s.ca2 or '-' }}</td>
          <td>{{ s.ca3 or '-' }}</td>
          <td>{{ s.ca_total }}</td>
          <td>{{ s.exam or '-' }}</td>
          <td>
            <strong>{{ s.total }}</strong>
            <span class="score-bar-wrap">
              <span class="score-bar" style="width:{{ s.total }}%"></span>
            </span>
          </td>
          <td><span class="grade-pill grade-{{ s.grade }}">{{ s.grade }}</span></td>
          <td style="color:var(--text-muted);font-size:12px;">{{ s.remark }}</td>
        </tr>
        {% endfor %}
      </tbody>
    </table>
  </div>
  {% else %}
  <div class="empty" style="padding:50px;">No scores recorded yet for this term.</div>
  {% endif %}
</div>

<!-- ASSIGNMENTS TAB -->
<div id="assignments" class="tab-content panel" style="display:none;">
  <div class="panel-header">
    <span class="panel-title">Assignments</span>
  </div>
  <div style="padding:16px;">
    {% if assignments %}
    <div class="assignment-list">
      {% for sub in assignments %}
      <div class="assignment-card">
        <div>
          <div class="a-title">{{ sub.assignment.title }}</div>
          <div class="a-meta">
            {{ sub.assignment.subject.name }}
            &nbsp;&middot;&nbsp; Due: {{ sub.assignment.due_date.strftime('%d %b %Y') }}
            {% if sub.teacher_remark %}&nbsp;&middot;&nbsp; "{{ sub.teacher_remark }}"{% endif %}
          </div>
        </div>
        <div style="display:flex;align-items:center;gap:14px;">
          {% if sub.score is not none %}
            <div class="a-score">{{ sub.score }}/{{ sub.assignment.max_score }}</div>
          {% endif %}
          <span class="status-pill status-{{ sub.status }}">{{ sub.status.title() }}</span>
        </div>
      </div>
      {% endfor %}
    </div>
    {% else %}
    <div class="empty" style="padding:50px;">No assignments this term yet.</div>
    {% endif %}
  </div>
</div>

<!-- NOTICES TAB -->
<div id="notices" class="tab-content panel" style="display:none;">
  <div class="panel-header">
    <span class="panel-title">School Notices &amp; Announcements</span>
  </div>
  <div class="panel-body">
    {% if announcements %}
      {% for a in announcements %}
      <div class="panel-row">
        <div>
          <div class="name">{{ a.title }}</div>
          <div class="meta">{{ a.created_at.strftime('%d %b %Y') }}{% if a.class_level %} &middot; {{ a.class_level.name }}{% else %} &middot; All classes{% endif %}</div>
          <div style="font-size:13px;color:var(--text);margin-top:6px;line-height:1.5;">{{ a.body }}</div>
        </div>
      </div>
      {% endfor %}
    {% else %}
      <div class="empty" style="padding:50px;">No announcements yet.</div>
    {% endif %}
  </div>
</div>

<!-- MESSAGES TAB -->
<div id="messages" class="tab-content" style="display:none;">
  <div class="message-form">
    <h3>Send a message to the school</h3>
    <form method="POST" action="{{ url_for('parent_portal.send_message') }}">
      <input type="hidden" name="csrf_token" value="{{ csrf_token() }}">
      <input type="text"     name="subject"  placeholder="Subject (e.g. About homework)">
      <textarea              name="body"     placeholder="Write your message here..."></textarea>
      <button type="submit" class="btn btn-primary" style="width:auto;padding:10px 28px;">Send Message</button>
    </form>
  </div>

  {% if messages %}
  <div class="message-thread">
    {% for m in messages %}
    <div class="msg-bubble from-{{ m.sender_role if m.sender_role != 'admin' else 'school' }}">
      <div>{{ m.body }}</div>
      <div class="msg-meta">
        {{ 'You' if m.sender_role == 'parent' else 'School' }}
        &nbsp;&middot;&nbsp; {{ m.created_at.strftime('%d %b %Y, %I:%M %p') }}
      </div>
    </div>
    {% endfor %}
  </div>
  {% endif %}
</div>

{% endif %}

<script>
function showTab(id, el) {
  event.preventDefault();
  document.querySelectorAll('.tab-content').forEach(t => t.style.display = 'none');
  document.querySelectorAll('.portal-tab').forEach(t => t.classList.remove('active'));
  document.getElementById(id).style.display = 'block';
  el.classList.add('active');
}
</script>
{% endblock %}

'@ | Set-Content -Path 'app\templates\parent\index.html' -Encoding UTF8

@'
{% extends 'parent/base.html' %}
{% block content %}
<div class="no-profile">
  <h2>No parent profile found</h2>
  <p>Your account exists but has no parent profile linked.<br>Please contact the school admin to set this up.</p>
</div>
{% endblock %}

'@ | Set-Content -Path 'app\templates\parent\no_profile.html' -Encoding UTF8

Write-Host ""
Write-Host "Parent portal ready!" -ForegroundColor Green
Write-Host "Restart: python run.py" -ForegroundColor Yellow
Write-Host "Parent login goes to: http://127.0.0.1:5000/parent" -ForegroundColor Cyan