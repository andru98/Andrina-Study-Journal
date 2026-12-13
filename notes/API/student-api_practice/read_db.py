import sqlite3

conn = sqlite3.connect("students.db")
cursor = conn.cursor()

# all students
cursor.execute("SELECT * FROM students")
for row in cursor.fetchall():
    print(row)

# one student that exists
cursor.execute("SELECT * FROM students WHERE roll_no = ?", ("R002",))
print(cursor.fetchone())

# one student that doesn't exist
cursor.execute("SELECT * FROM students WHERE roll_no = ?", ("R999",))
print(cursor.fetchone())

conn.close()

#SQLite is an embedded database, used in phones, browsers and small apps. PostgreSQL is a client-server database for many users at once.