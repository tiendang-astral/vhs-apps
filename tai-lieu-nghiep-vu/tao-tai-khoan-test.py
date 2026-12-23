"""Tạo bộ tài khoản test dùng chung để rà soát nghiệp vụ – CHỈ chạy ở máy local.

Chạy (từ thư mục vhs-app):
    docker exec -i timori_qttc_app python - < tai-lieu-nghiep-vu/tao-tai-khoan-test.py

Chạy lại nhiều lần không sao: tài khoản / phòng ban đã có thì giữ nguyên, chỉ đặt lại mật khẩu.
Danh sách và cách dùng: tai-lieu-nghiep-vu/TAI-KHOAN-TEST.md
"""
import sys

from app.config import settings
from app.db import get_db
from app.http import now_iso
from app.security import hash_password

if settings.APP_URL and 'localhost' not in settings.APP_URL and '127.0.0.1' not in settings.APP_URL:
    sys.exit(f'Dừng: APP_URL={settings.APP_URL} không phải máy local. Script này chỉ chạy ở local.')

PASSWORD = 'Test@2026'
CO = 'VHS'
ALL_PERMS = 'cashbook.create,partner_payment.create,cash_fund.create,payroll.create,payroll.approve,loan.create,bank.reconcile'

# username, họ tên, vai trò, công ty (None = toàn tập đoàn), quyền, quyền phần mềm kế toán, phòng ban, chức danh
USERS = [
    ('test.chutich', 'Test Chủ tịch', 'chairman', None, '', '', None, 'Chủ tịch'),
    ('test.cfo', 'Test Giám đốc tài chính', 'cfo', None, '', '', None, 'Giám đốc tài chính'),
    ('test.ksnb', 'Test Kiểm soát nội bộ', 'auditor', None, '', '', None, 'Kiểm soát nội bộ'),
    ('test.nganquy', 'Test Ngân quỹ', 'treasury', None, '', '', 'tc', 'Ngân quỹ – Thanh toán'),
    ('test.it', 'Test Quản trị hệ thống', 'admin', None, '', '', None, 'Quản trị hệ thống'),
    ('test.giamdoc', 'Test Giám đốc khối', 'director', CO, '', '', None, 'Giám đốc khối VHS'),
    ('test.kttruong', 'Test Kế toán trưởng nhóm', 'group_chief', CO, '', '', 'tc', 'Kế toán trưởng nhóm'),
    ('test.ktth', 'Test KTTH', 'chief_accountant', CO, '', '', 'tc', 'Kế toán tổng hợp'),
    ('test.ketoan', 'Test Kế toán viên', 'staff', CO, ALL_PERMS, 'write', 'tc', 'Kế toán viên'),
    ('test.ktngansach', 'Test Kế toán ngân sách', 'budget', CO, '', '', 'tc', 'Kế toán ngân sách – vay vốn'),
    ('test.truonghcns', 'Test Trưởng phòng HCNS', 'hr_head', CO, '', '', 'hc', 'Trưởng phòng HCNS'),
    ('test.hcns', 'Test Nhân viên HCNS', 'hr', 'VHS,DP', '', '', 'hc', 'Nhân viên HCNS'),
    ('test.qlhd', 'Test Quản lý hợp đồng', 'contract_mgr', CO, '', '', 'kd', 'Quản lý hợp đồng'),
    ('test.phutrachhd', 'Test Phụ trách hợp đồng', 'executor', CO, '', '', 'kd', 'Phụ trách dự án'),
    ('test.phapche', 'Test Pháp chế', 'legal', CO, '', '', 'hc', 'Pháp chế'),
    ('test.truongbp', 'Test Trưởng phòng Kinh doanh', 'employee', CO, '', '', 'kd', 'Trưởng phòng Kinh doanh'),
    ('test.nhanvien', 'Test Nhân viên A', 'employee', CO, '', '', 'kd', 'Nhân viên kinh doanh'),
    ('test.nhanvien2', 'Test Nhân viên B', 'employee', CO, '', '', 'kd', 'Nhân viên kinh doanh'),
    # bổ sung 22/12/2026 cho các tình huống đặc biệt
    ('test.thuviec', 'Test Nhân viên thử việc', 'employee', CO, '', '', 'kd', 'Nhân viên kinh doanh (thử việc)'),
    ('test.khongcaptren', 'Test Nhân viên chưa có cấp trên', 'employee', CO, '', '', None, 'Nhân viên'),
    ('test.giamdoc.dp', 'Test Giám đốc công ty DP', 'director', 'DP', '', '', None, 'Giám đốc công ty DP'),
    ('test.ketoan.dp', 'Test Kế toán viên DP', 'staff', 'DP', ALL_PERMS, 'write', None, 'Kế toán viên'),
    ('test.ketoan.mpn', 'Test Kế toán viên MPN', 'staff', 'MPN', ALL_PERMS, 'write', None, 'Kế toán viên'),
    ('test.ktth.mpn', 'Test KTTH MPN', 'chief_accountant', 'MPN', '', '', None, 'Kế toán tổng hợp'),
]
# ngày vào làm / hết thử việc riêng (mặc định 02/01/2025 – 01/03/2025)
DATES = {'test.thuviec': ('2026-12-15', '2027-02-15')}
# công ty chính (mặc định VHS)
HOME = {'test.giamdoc.dp': 'DP', 'test.ketoan.dp': 'DP', 'test.ketoan.mpn': 'MPN', 'test.ktth.mpn': 'MPN'}
# mã phòng ban: tên, trưởng phòng
DEPTS = {'kd': ('Phòng Kinh doanh (TEST)', 'test.truongbp'),
         'tc': ('Phòng Tài chính – Kế toán (TEST)', 'test.kttruong'),
         'hc': ('Phòng Hành chính nhân sự (TEST)', 'test.truonghcns')}
# trưởng phòng báo cáo cho Giám đốc khối
HEAD_MANAGER = 'test.giamdoc'

with get_db() as db:
    co = db.one('SELECT id FROM companies WHERE code=?', [CO])
    if not co:
        sys.exit(f'Không có công ty {CO} trong dữ liệu local')
    cos = {r['code']: r['id'] for r in db.all('SELECT id, code FROM companies')}
    pw, ids = hash_password(PASSWORD), {}
    for un, name, role, cocode, perms, acc, _d, _t in USERS:
        un = un.lower()
        old = db.one('SELECT id FROM users WHERE username=?', [un])
        if old:
            db.execute('UPDATE users SET password_hash=?, active=1, must_change_pw=0 WHERE id=?', [pw, old['id']])
            ids[un] = old['id']
        else:
            ids[un] = db.insert('users', dict(username=un, full_name=name, role=role, password_hash=pw, permissions=perms, acc_access=acc,
                                              active=1, created_at=now_iso(), must_change_pw=0, notify_email=0, notify_zalo=0, work_off=0))
        for code in (cocode or '').split(','):
            if code and not db.one('SELECT 1 FROM user_companies WHERE user_id=? AND company_id=?', [ids[un], cos[code]]):
                db.execute('INSERT INTO user_companies (user_id, company_id) VALUES (?, ?)', [ids[un], cos[code]])
    dept_ids = {}
    for key, (dname, head) in DEPTS.items():
        d = db.one('SELECT id FROM work_depts WHERE company_id=? AND name=?', [co['id'], dname])
        dept_ids[key] = d['id'] if d else db.insert('work_depts', dict(company_id=co['id'], name=dname, head_id=ids[head.lower()], active=1, created_at=now_iso()))
    heads = {h.lower() for _n, h in DEPTS.values()}
    for un, _n, role, _c, _p, _a, dkey, title in USERS:
        un = un.lower()
        if role in ('admin', 'chairman'):
            continue
        jd, pe = DATES.get(un, ('2025-01-02', '2025-03-01'))
        prof = dict(dept_id=dept_ids.get(dkey), title=title, join_date=jd, probation_end=pe, home_company_id=cos[HOME.get(un, CO)],
                    manager_id=ids[HEAD_MANAGER] if un in heads else None, updated_at=now_iso())
        old = db.one('SELECT id FROM work_profiles WHERE user_id=?', [ids[un]])
        if old:
            db.update('work_profiles', old['id'], prof)
        else:
            db.insert('work_profiles', dict(prof, user_id=ids[un]))
    from app.services import resphist
    resphist.sync(db)
print(f'Đã tạo / cập nhật {len(USERS)} tài khoản test, mật khẩu chung: {PASSWORD}')
