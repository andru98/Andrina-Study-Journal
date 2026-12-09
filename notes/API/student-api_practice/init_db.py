import sqlite3
conn= sqlite3.connect('students.db')
cur = conn.cursor()
cur.execute("""
    CREATE TABLE IF NOT EXISTS students (
        id      INTEGER PRIMARY KEY,
        roll_no TEXT NOT NULL UNIQUE,
        name    TEXT NOT NULL,
        email   TEXT UNIQUE,
        phone   TEXT
    )
""")

conn.commit()   # save changes
conn.close()    # release the connection
print("Table ready")