"""Generates SYNTHETIC messy source data for the University Library Analytics warehouse.
Outputs: book_transactions.csv, digital_usage.xlsx, room_bookings.csv,
         student_master.csv, book_catalog.csv  (all in this folder). Seeded = reproducible."""
import random, os
from datetime import date, timedelta
import numpy as np, pandas as pd

random.seed(42); np.random.seed(42)
OUT = os.path.dirname(os.path.abspath(__file__))
START, END = date(2024, 1, 1), date(2024, 12, 31)

# ---------- reference data ----------
DEPTS = {  # canonical -> variants seen in the three systems
 "Computer Science":    dict(book=["CS","Computer Science","CompSci"], fac=["CS","Computer Science","Comp Sci"]),
 "Engineering":         dict(book=["ENG","Engineering","Engr"],        fac=["ENG","Engineering","Engr"]),
 "Business":            dict(book=["BUS","Business","Biz Admin"],       fac=["BUS","Business","Biz"]),
 "Health Sciences":     dict(book=["HLTH","Health Sciences","Health Sci"], fac=["HLTH","Health Sciences","HS"]),
 "Education":           dict(book=["EDU","Education","Educ"],           fac=["EDU","Education","Educ"]),
 "Agriculture":         dict(book=["AGR","Agriculture","Agric"],        fac=["AGR","Agriculture","Agric"]),
 "Law":                 dict(book=["LAW","Law","Legal Studies"],        fac=["LAW","Law","Legal"]),
}
dept_names = list(DEPTS)
dept_w = np.array([.22,.20,.17,.14,.10,.09,.08])

# student master (clean reference used for the Department lookup rule)
students = []
for n in range(1, 401):
    d = np.random.choice(dept_names, p=dept_w)
    lvl = "Graduate" if random.random() < .22 else "Undergraduate"
    students.append((f"STU-2024-{n:03d}", d, lvl))
sm = pd.DataFrame(students, columns=["StudentID","Department","Level"])
sm.to_csv(f"{OUT}/student_master.csv", index=False)
sid_dept = dict(zip(sm.StudentID, sm.Department))

# book catalog (synthetic ISBNs and titles)
subjects = ["Data Structures","Databases","Calculus","Thermodynamics","Accounting","Marketing","Anatomy","Public Health",
            "Pedagogy","Child Development","Soil Science","Crop Production","Contract Law","Criminal Law","Statistics",
            "Machine Learning","Circuits","Economics","Nursing Practice","Curriculum Design"]
cat_rows = []
for i in range(60):
    cat = random.choices(["Textbook","Reference","Fiction"], [.55,.2,.25])[0]
    subj = random.choice(subjects) if cat != "Fiction" else "Collected Stories"
    title = f"{subj}: {'Core Concepts' if cat=='Textbook' else 'Handbook' if cat=='Reference' else 'Vol.'} {i+1}"
    cat_rows.append((f"978-{random.randint(10**9,10**10-1)}", title, cat))
cat = pd.DataFrame(cat_rows, columns=["BookISBN","Title","BookCategory"])
cat.to_csv(f"{OUT}/book_catalog.csv", index=False)
book_w = 1/np.arange(1, 61)**0.8; book_w /= book_w.sum()

# ---------- helpers ----------
month_w = {1:.9,2:1.0,3:1.1,4:1.0,5:1.25,6:.7,7:.45,8:.5,9:1.0,10:1.1,11:1.3,12:1.0}
dow_w   = {0:1.0,1:1.2,2:1.2,3:1.1,4:.8,5:.35,6:.1}
def rand_date(extra=lambda d:1.0):
    while True:
        d = START + timedelta(days=random.randint(0, (END-START).days))
        if random.random() < month_w[d.month]/1.3 * dow_w[d.weekday()]/1.2 * extra(d):
            return d
OUTAGE = (date(2024,9,16), date(2024,9,22))   # planted anomaly: system outage week
def outage(d): return 0.08 if OUTAGE[0] <= d <= OUTAGE[1] else 1.0
physical_trend = lambda d: outage(d) * (1.15 - 0.30*d.month/12)   # physical slowly declines
digital_trend  = lambda d: outage(d) * (0.70 + 0.60*d.month/12)   # digital grows
room_trend     = lambda d: outage(d)

# ---------- Source 1: book_transactions.csv ----------
rows = []
N_BOOKS = 3200
for i in range(N_BOOKS):
    tid = 1001 + i
    sid = random.choice(sm.StudentID.values)
    b = cat.iloc[np.random.choice(60, p=book_w)]
    co = rand_date(physical_trend)
    span = {"Textbook":(14,45), "Fiction":(7,28), "Reference":(1,7)}[b.BookCategory]
    ret = co + timedelta(days=random.randint(*span))
    ret = None if (random.random() < .15 or ret > END) else ret
    dv = DEPTS[sid_dept[sid]]["book"]
    dep = random.choices(dv, [.4,.4,.2])[0]
    dep = None if random.random() < .03 else dep
    rows.append([tid, sid, b.BookISBN, co, ret, dep, b.BookCategory])
bt = pd.DataFrame(rows, columns=["TransactionID","StudentID","BookISBN","CheckoutDate","ReturnDate","Department","BookCategory"])
# duplicates: exact (same TransactionID) and logical (new ID, same student/book/date)
exact = bt.sample(frac=.012, random_state=1)
logical = bt.sample(frac=.010, random_state=2).copy()
logical["TransactionID"] = range(1001+N_BOOKS, 1001+N_BOOKS+len(logical))
bt = pd.concat([bt, exact, logical]).sample(frac=1, random_state=3).sort_values("TransactionID", kind="stable").reset_index(drop=True)
def fmt_book_date(d, tid):
    if d is None or pd.isna(d): return ""
    return d.strftime("%d/%m/%Y") if tid <= 1700 else d.strftime("%Y-%m-%d")   # legacy rows: DD/MM/YYYY
bt["CheckoutDate"] = [fmt_book_date(d,t) for d,t in zip(bt.CheckoutDate, bt.TransactionID)]
bt["ReturnDate"]   = [fmt_book_date(d,t) for d,t in zip(bt.ReturnDate, bt.TransactionID)]
bt.to_csv(f"{OUT}/book_transactions.csv", index=False)

# ---------- Source 2: digital_usage.xlsx (3 sheets, 3 date formats) ----------
ut_opts = ["Student","Staff","Faculty","Grad Student"]; ut_w = [.55,.08,.12,.25]
rt_variants = {"E-book":["E-book","e-Book","E-Book","e-book"], "Journal":["Journal","journal","JOURNAL"], "Article":["Article","article"]}
def fmt_dig(d, sheet):
    if sheet == 0: return d.strftime("%m/%d/%Y")          # 01/15/2024
    if sheet == 1: return d.strftime("%Y-%d-%m")          # 2024-15-01 (day before month!)
    return d.strftime("%b %d, %Y")                        # Jan 15, 2024
dig = {0:[],1:[],2:[]}
N_DIG = 2800
for _ in range(N_DIG):
    d = rand_date(digital_trend)
    sh = 0 if d.month <= 6 else 1 if d.month <= 9 else 2
    dept = np.random.choice(dept_names, p=dept_w)
    fac = random.choice(DEPTS[dept]["fac"])
    rt = random.choices(list(rt_variants), [.5,.3,.2])[0]
    cnt = int(np.random.geometric(.18))
    if random.random() < .015: cnt = random.randint(1000,1500)
    cnt_val = f"{cnt:,}" if cnt >= 1000 else (str(cnt) if random.random() < .06 else cnt)
    dur = None if random.random() < (.55 if sh == 0 else .05) else random.choice([15,30,45,60,90,120])
    dig[sh].append([fmt_dig(d, sh), random.choices(ut_opts, ut_w)[0], random.choice(rt_variants[rt]), fac, cnt_val, dur])
cols = ["Date","UserType","ResourceType","Faculty","DownloadCount","Duration_Minutes"]
with pd.ExcelWriter(f"{OUT}/digital_usage.xlsx") as xw:
    for sh, name in enumerate(["Jan-Jun 2024","Jul-Sep 2024","Oct-Dec 2024"]):
        pd.DataFrame(dig[sh], columns=cols).to_excel(xw, sheet_name=name, index=False)

# ---------- Source 3: room_bookings.csv ----------
rooms = {"101":.20,"102":.15,"103":.12,"104":.10,"105":.08,"201":.10,"202":.08,"203":.07,"204":.05,"205":.05}
slots = {"Morning":["Morning","8AM-10AM","AM"], "Afternoon":["Afternoon","1PM-3PM","PM"], "Evening":["Evening","6PM-8PM","EVE"]}
slot_w = [.30,.45,.25]
purposes = ["Study","Group Project","Meeting"]; pur_w = [.45,.40,.15]
def room_fmt(n): return random.choice([f"R{n}", f"R-{n}", f"Room{n}"])
rb = []
N_ROOM = 2300
for i in range(N_ROOM):
    d = rand_date(room_trend)
    slot = random.choices(list(slots), slot_w)[0]
    n = random.choices(list(rooms), list(rooms.values()))[0]
    sid = None if random.random() < .08 else random.choice(sm.StudentID.values)
    dur = random.choice([1.0,1.5,2.0,2.0,2.5,3.0,3.5])
    dstr = d.strftime("%Y-%m-%d") if random.random() < .5 else d.strftime("%d-%b-%Y")
    durv = f"{dur}" if random.random() < .3 else dur
    rb.append([5001+i, room_fmt(n), dstr, random.choice(slots[slot]), sid, durv, random.choices(purposes, pur_w)[0]])
rb = pd.DataFrame(rb, columns=["BookingID","RoomNumber","BookingDate","TimeSlot","StudentID","DurationHours","Purpose"])
d_exact = rb.sample(frac=.015, random_state=5)                      # same BookingID twice
d_near = rb.sample(frac=.010, random_state=6).copy()                # new ID, same booking
d_near["BookingID"] = range(5001+N_ROOM, 5001+N_ROOM+len(d_near))
rb = pd.concat([rb, d_exact, d_near]).sort_values("BookingID", kind="stable").reset_index(drop=True)
rb.to_csv(f"{OUT}/room_bookings.csv", index=False)
print("done")
