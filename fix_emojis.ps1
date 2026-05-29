@'
{% extends 'base.html' %}
{% block title %}Dashboard — Maria Kiddies School{% endblock %}
{% block page_title %}Dashboard{% endblock %}

{% block content %}

<div class="quick-actions">
  <a href="{{ url_for('dashboard.students') }}" class="quick-btn">+ Add Student</a>
  <a href="{{ url_for('academic.scores') }}" class="quick-btn">+ Enter Scores</a>
  <a href="{{ url_for('finance.payments') }}" class="quick-btn">+ Record Payment</a>
  <a href="{{ url_for('communication.announcements') }}" class="quick-btn">+ Post Announcement</a>
</div>

<div class="stats-grid">
  <div class="stat-card">
    <div class="stat-info">
      <div class="label">Total Students</div>
      <div class="value">{{ stats.students }}</div>
      <div class="sub">{{ stats.active_students }} active</div>
    </div>
    <div class="stat-icon green" style="font-size:22px;font-weight:700;color:var(--green);">S</div>
  </div>
  <div class="stat-card">
    <div class="stat-info">
      <div class="label">Teachers</div>
      <div class="value">{{ stats.teachers }}</div>
      <div class="sub">{{ stats.classes }} classes</div>
    </div>
    <div class="stat-icon gold" style="font-size:22px;font-weight:700;color:var(--gold);">T</div>
  </div>
  <div class="stat-card">
    <div class="stat-info">
      <div class="label">Fees Collected</div>
      <div class="value">N{{ "{:,.0f}".format(stats.fees_collected) }}</div>
      <div class="sub">This term</div>
    </div>
    <div class="stat-icon blue" style="font-size:22px;font-weight:700;color:#1a56db;">F</div>
  </div>
  <div class="stat-card">
    <div class="stat-info">
      <div class="label">Announcements</div>
      <div class="value">{{ stats.announcements }}</div>
      <div class="sub">Published</div>
    </div>
    <div class="stat-icon pink" style="font-size:22px;font-weight:700;color:#9d174d;">A</div>
  </div>
</div>

<div class="panels-grid">
  <div class="panel">
    <div class="panel-header">
      <span class="panel-title">Recent Students</span>
      <a href="{{ url_for('dashboard.students') }}" class="panel-link">View all &rarr;</a>
    </div>
    <div class="panel-body">
      {% if recent_students %}
        {% for s in recent_students %}
        <div class="panel-row">
          <div>
            <div class="name">{{ s.full_name }}</div>
            <div class="meta">{{ s.class_level.name if s.class_level else '-' }} &middot; {{ s.admission_number }}</div>
          </div>
          <span class="badge badge-green">Active</span>
        </div>
        {% endfor %}
      {% else %}
        <div class="empty">No students yet. <a href="{{ url_for('dashboard.students') }}" style="color:var(--green)">Add one &rarr;</a></div>
      {% endif %}
    </div>
  </div>

  <div class="panel">
    <div class="panel-header">
      <span class="panel-title">Recent Announcements</span>
      <a href="{{ url_for('communication.announcements') }}" class="panel-link">View all &rarr;</a>
    </div>
    <div class="panel-body">
      {% if recent_announcements %}
        {% for a in recent_announcements %}
        <div class="panel-row">
          <div>
            <div class="name">{{ a.title }}</div>
            <div class="meta">{{ a.created_at.strftime('%d %b %Y') }}{% if a.class_level %} &middot; {{ a.class_level.name }}{% else %} &middot; All classes{% endif %}</div>
          </div>
          <span class="badge badge-blue">Published</span>
        </div>
        {% endfor %}
      {% else %}
        <div class="empty">No announcements yet.</div>
      {% endif %}
    </div>
  </div>

  <div class="panel">
    <div class="panel-header">
      <span class="panel-title">Recent Payments</span>
      <a href="{{ url_for('finance.payments') }}" class="panel-link">View all &rarr;</a>
    </div>
    <div class="panel-body">
      {% if recent_payments %}
        {% for p in recent_payments %}
        <div class="panel-row">
          <div>
            <div class="name">{{ p.student.full_name }}</div>
            <div class="meta">{{ p.fee_item.name }} &middot; {{ p.payment_date.strftime('%d %b') }}</div>
          </div>
          <span class="badge badge-green">N{{ "{:,.0f}".format(p.amount_paid) }}</span>
        </div>
        {% endfor %}
      {% else %}
        <div class="empty">No payments recorded yet.</div>
      {% endif %}
    </div>
  </div>

  <div class="panel">
    <div class="panel-header">
      <span class="panel-title">Parent Messages</span>
      <a href="{{ url_for('communication.messages') }}" class="panel-link">View all &rarr;</a>
    </div>
    <div class="panel-body">
      {% if recent_messages %}
        {% for m in recent_messages %}
        <div class="panel-row">
          <div>
            <div class="name">{{ m.parent.full_name }}</div>
            <div class="meta">{{ m.subject or 'No subject' }} &middot; {{ m.created_at.strftime('%d %b') }}</div>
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
Write-Host "Fixed! Refresh your browser." -ForegroundColor Green