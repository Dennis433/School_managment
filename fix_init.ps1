$content = @'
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

    from flask import redirect
    @app.route('/')
    def index():
        return redirect('/admin')

    return app
'@

$content | Set-Content -Path 'app\__init__.py' -Encoding UTF8
Write-Host "Fixed! Now restart with: python run.py" -ForegroundColor Green