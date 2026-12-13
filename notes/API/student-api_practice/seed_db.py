import sqlite3
conn = sqlite3.connect('students.db')
cursor = conn.cursor()

students = [
    ("R001", "Asha Rai", "asha@example.com", "555-0101"),
    ("R002", "Ben Cole", "ben@example.com", "555-0102"),
    ("R003", "Chen Li", "chen@example.com", "555-0103"),
]
cursor.execute("DELETE FROM students")
cursor.executemany(
    "INSERT INTO students (roll_no, name, email, phone) VALUES (?, ?, ?, ?)",
    students,
)

conn.commit()
conn.close()
print("Inserted", len(students), "students")