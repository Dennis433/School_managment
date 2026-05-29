$content = @'
from flask_admin import Admin
from flask_admin.contrib.sqla import ModelView
from flask import redirect, url_for
from flask_login import current_user


class SecureModelView(ModelView):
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
        name='Maria Kiddies School - Admin',
        template_mode='bootstrap4',
        url='/admin'
    )

    admin.add_view(SecureModelView(User,    db.session, name='Users',    category='People'))
    admin.add_view(SecureModelView(Teacher, db.session, name='Teachers', category='People'))
    admin.add_view(SecureModelView(Parent,  db.session, name='Parents',  category='People'))
    admin.add_view(SecureModelView(Student, db.session, name='Students', category='People'))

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
'@

$content | Set-Content -Path 'app\admin\__init__.py' -Encoding UTF8
Write-Host "Fixed!" -ForegroundColor Green