# Maria Kiddies School - Signup + Login Fix
Write-Host "Applying signup + login fix..." -ForegroundColor Cyan

@'
from flask_wtf import FlaskForm
from wtforms import StringField, PasswordField
from wtforms.validators import DataRequired, Length, EqualTo

class LoginForm(FlaskForm):
    email    = StringField('Email',    validators=[DataRequired()])
    password = PasswordField('Password', validators=[DataRequired()])

class SignupForm(FlaskForm):
    first_name = StringField('First Name', validators=[DataRequired(), Length(min=2, max=80)])
    last_name  = StringField('Last Name',  validators=[DataRequired(), Length(min=2, max=80)])
    phone      = StringField('Phone Number', validators=[DataRequired()])
    email      = StringField('Email Address', validators=[DataRequired()])
    password   = PasswordField('Password', validators=[DataRequired(), Length(min=6)])
    confirm    = PasswordField('Confirm Password', validators=[DataRequired(), EqualTo('password', message='Passwords must match')])

'@ | Set-Content -Path 'app\auth\forms.py' -Encoding UTF8

@'
from flask import render_template, redirect, url_for, flash, request
from flask_login import login_user, logout_user, login_required
from app.auth import auth
from app.auth.forms import LoginForm, SignupForm
from app.models import User, Parent
from app.extensions import db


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
        email = form.email.data.strip().lower()
        if User.query.filter(User.email.ilike(email)).first():
            flash('An account with that email already exists.', 'danger')
            return render_template('auth/signup.html', form=form)

        user = User(email=email, role='parent', is_active=True)
        user.set_password(form.password.data)
        db.session.add(user)
        db.session.flush()

        parent = Parent(
            user_id=user.id,
            first_name=form.first_name.data.strip(),
            last_name=form.last_name.data.strip(),
            phone=form.phone.data.strip(),
            email=email,
        )
        db.session.add(parent)
        db.session.commit()

        flash('Account created! You can now log in.', 'success')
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

  <div class="login-right" style="width:520px;">
    <div class="login-form-wrap">
      <h2>Create account</h2>
      <p class="sub">Parent registration — fill in your details</p>

      {% with messages = get_flashed_messages(with_categories=true) %}
        {% if messages %}
          {% for category, message in messages %}
            <div class="alert alert-{{ category }}">{{ message }}</div>
          {% endfor %}
        {% endif %}
      {% endwith %}

      <form method="POST" action="{{ url_for('auth.signup') }}">
        {{ form.hidden_tag() }}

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

        <div style="background:#fdf3e1;border:1px solid #f5d08a;border-radius:8px;padding:12px 14px;font-size:12.5px;color:#92610a;margin-bottom:18px;">
          After registering, please visit the school office so admin can link your child to your account.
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

Write-Host "Done! Restart: python run.py" -ForegroundColor Green
Write-Host "Login:  http://127.0.0.1:5000/auth/login" -ForegroundColor Cyan
Write-Host "Signup: http://127.0.0.1:5000/auth/signup" -ForegroundColor Cyan