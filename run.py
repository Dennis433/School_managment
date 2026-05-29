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
            print('âœ“ Admin user created: admin@mariakiddies.com / admin123')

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
            print('âœ“ 2024/2025 session + 3 terms created')

        db.session.commit()
        print('âœ“ All classes created')
        print('\nðŸŽ‰ Database seeded for Maria Kiddies School!')
        print('   Visit: http://127.0.0.1:5000/admin')
        print('   Login: admin@mariakiddies.com / admin123')


if __name__ == '__main__':
    app.run(debug=True)

