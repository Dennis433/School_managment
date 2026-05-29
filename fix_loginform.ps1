@'
from flask_wtf import FlaskForm
from wtforms import StringField, PasswordField
from wtforms.validators import DataRequired

class LoginForm(FlaskForm):
    email    = StringField('Email',    validators=[DataRequired()])
    password = PasswordField('Password', validators=[DataRequired()])
'@ | Set-Content -Path 'app\auth\forms.py' -Encoding UTF8
Write-Host "Fixed! Restart with: python run.py" -ForegroundColor Green