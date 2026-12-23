#!/usr/bin/env python3
"""Write report/schema/schema.tex, the single-page database schema document.

Usage: scripts/make_schema_tex.py

Reads report/schema/schema_columns.txt, a column list exported from the
Oracle schema (one line per column:
TABLE|position|COLUMN|nullable Y/N|PK|referenced tables|UK|data type),
so the relations and foreign keys always match db/create_tables.sql. The third
column (relations of Section 7.1 that were merged) and the constraint list are
written by hand below. Compile the result with pdflatex to get
CENG315_G8_Database_Schema.pdf.
"""

import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "report" / "schema" / "schema_columns.txt"
OUT = ROOT / "report" / "schema" / "schema.tex"

# Tables in the order of Section 7.2, with the relations of the ER diagram that
# were combined into them (crossed out in the document) or a remark.
GONE, NOTE = "gone", "note"
TABLES = {
    "PERSON": [],
    "PERSON_PHONE": [(NOTE, "multivalued attribute {phone} of Person")],
    "MEMBER": [(NOTE, "subclass of Person, stays a separate relation")],
    "INSTRUCTOR": [(NOTE, "subclass of Person, stays a separate relation")],
    "STAFF": [(NOTE, "subclass of Person, stays a separate relation")],
    "MEMBERSHIP_TYPE": [],
    "MEMBERSHIP": [(GONE, "holds(_person_id_, _start_date_)"),
                   (GONE, "of_type(_person_id_, _start_date_, type_id)")],
    "ROOM": [],
    "MACHINE_TYPE": [],
    "MACHINE": [(GONE, "classified_as(_machine_id_, machine_type_id)"),
                (GONE, "located_in(_machine_id_, room_id)")],
    "CERTIFICATION": [(GONE, "earns(_cert_id_, person_id)"),
                      (GONE, "for_type(_cert_id_, machine_type_id)"),
                      (GONE, "issues(_cert_id_, person_id)")],
    "RESERVATION": [(GONE, "makes(_reservation_id_, person_id)"),
                    (GONE, "room_reservation(_reservation_id_, attendee_count)"),
                    (GONE, "machine_reservation(_reservation_id_)"),
                    (GONE, "books_room(_reservation_id_, room_id)"),
                    (GONE, "books_machine(_reservation_id_, machine_id)")],
    "WORKSHOP": [(GONE, "held_in(_workshop_id_, room_id)"),
                 (GONE, "covers(_workshop_id_, machine_type_id)")],
    "WORKSHOP_INSTRUCTOR": [(NOTE, "conducts: M : N, stays a separate relation")],
    "WORKSHOP_REGISTRATION": [(NOTE, "registers_for: M : N, stays a separate relation")],
    "INCIDENT": [(GONE, "reports(_incident_id_, person_id)"),
                 (GONE, "occurred_in(_incident_id_, room_id)")],
    "INCIDENT_MEMBER": [(NOTE, "involves_member: M : N, stays a separate relation")],
    "INCIDENT_MACHINE": [(NOTE, "involves_machine: M : N, stays a separate relation")],
}
MEMBERS = [
    ("Arda Tabaklar", "330201002"),
    ("Ulaş Gökkaya", "320201009"),
    ("Barkın Durgut", "320201030"),
    ("Bilal Kesebir", "330201123"),
    ("Rıfat Gürer Solak", "330201115"),
]




def tex(text):
    return text.replace("_", r"\_\allowbreak{}").replace("{phone}", r"\{phone\}")


def title(table):
    return "_".join(w.capitalize() for w in table.split("_"))


def keys(text):
    """_name_ marks a primary key attribute: underline it."""
    parts = re.split(r"(?<=[( ])_(\w+?)_(?=[,)])", text)
    return "".join(rf"\underline{{{tex(p)}}}" if i % 2 else tex(p) for i, p in enumerate(parts))


def main():
    tables = {}
    for line in SRC.read_text(encoding="utf-8").splitlines():
        table, _, column, nullable, pk, fk, uk, _ = line.split("|")
        tables.setdefault(table, []).append(
            dict(name=column.lower(), null=nullable == "Y", pk=pk == "PK", fk=fk, uk=uk == "UK"))
    assert sorted(TABLES) == sorted(tables), "TABLES does not match the schema"

    rows = []
    for table, merged in TABLES.items():
        attributes, foreign = [], []
        for c in tables[table]:
            name = tex(c["name"])
            if c["fk"]:
                name = rf"\textbf{{{name}}}"
                foreign.append(rf"{tex(c['name'])} $\to$ {tex(title(c['fk']))}"
                               + (" (NULL allowed)" if c["null"] else ""))
            if c["pk"]:
                name = rf"\underline{{{name}}}"
            attributes.append(name)
        combined = [rf"\gone{{{keys(t)}}}" if kind == GONE else tex(t) for kind, t in merged]
        rows.append(rf"\textbf{{{tex(title(table))}}}({', '.join(attributes)}) & "
                    + (r"\newline ".join(foreign) or "--") + " & "
                    + (r"\newline ".join(combined) or "--") + r" \\\hline")

    optional = "; ".join(f"{title(t)}: " + ", ".join(c["name"] for c in tables[t] if c["null"])
                         for t in TABLES if any(c["null"] for c in tables[t]))
    unique = ", ".join(f"{title(t)}.{c['name']}" for t in TABLES for c in tables[t] if c["uk"])
    members = r" \enspace\textbullet\enspace ".join(f"{n} ({i})" for n, i in MEMBERS)
    text = TEMPLATE
    for mark, value in (("%MEMBERS%", members), ("%BODY%", "\n".join(rows)),
                        ("%OPTIONAL%", tex(optional)), ("%UNIQUE%", tex(unique))):
        text = text.replace(mark, value)
    OUT.write_text(text, encoding="utf-8")
    print(OUT.relative_to(ROOT))


TEMPLATE = r"""% Generated by scripts/make_schema_tex.py from report/schema/schema_columns.txt
\documentclass[8pt]{extarticle}
\usepackage[T1]{fontenc}
\usepackage[utf8]{inputenc}
\usepackage{tgheros}
\renewcommand{\familydefault}{\sfdefault}
\usepackage[a4paper,landscape,margin=1cm,top=0.7cm,bottom=0.6cm]{geometry}
\usepackage{array}
\usepackage{multicol}
\usepackage[table]{xcolor}
\pagestyle{empty}
\setlength{\parindent}{0pt}
\setlength{\tabcolsep}{4pt}
\renewcommand{\arraystretch}{1.08}
\definecolor{head}{HTML}{DCE6F2}
\arrayrulecolor{black!35}
\newsavebox{\gonebox}
\newcommand{\gone}[1]{\leavevmode\sbox{\gonebox}{#1}\rlap{\rule[0.55ex]{\wd\gonebox}{0.5pt}}\usebox{\gonebox}}
\newcommand{\rul}[1]{\textbf{#1:}}
\begin{document}
\begin{center}
{\Large\bfseries CENG315 G8 -- Makerspace Management System}\\[1pt]
{\large Final Database Schema}\\[2pt]
\textbf{Group Number: G8} \enspace\textbullet\enspace %MEMBERS%
\end{center}
\vspace{-3pt}
\fontsize{8}{9.5}\selectfont
\begin{tabular}{|>{\raggedright\arraybackslash}p{0.495\linewidth}|>{\raggedright\arraybackslash}p{0.225\linewidth}|>{\raggedright\arraybackslash}p{0.243\linewidth}|}
\hline\rowcolor{head}\textbf{Relation} (\underline{primary key}, \textbf{foreign key}) & \textbf{Foreign keys} & \textbf{Combined into this relation}\\\hline
%BODY%
\end{tabular}

\vspace{3pt}
\fontsize{7.4}{9}\selectfont
\rul{Derived attributes} age, is\_valid, duration and registered\_count are not stored; queries compute them.
role\_count, lead\_count and involvement\_count are counters kept by triggers for the deferred CHECKs.\par
\textbf{Constraints}\par
\rul{NOT NULL} all columns except %OPTIONAL%.\par
\rul{UNIQUE} %UNIQUE%; one LEAD per workshop in Workshop\_Instructor (unique function-based index).\par
\rul{ON DELETE} no clause on any foreign key (Oracle default NO ACTION): a referenced row cannot be deleted.\par
\rul{CHECK} every DATE column holds a day without a time of day, and:\par\vspace{-9pt}
\setlength{\columnsep}{0.6cm}\setlength{\multicolsep}{9pt plus 0pt minus 2pt}
\begin{multicols}{2}\raggedright
Staff: staff\_role IN ('MANAGER', 'FRONT\_DESK', 'TECHNICIAN')\par
Instructor: hourly\_rate $\ge$ 0\par
Membership\_Type: duration\_months, max\_weekly\_hours $>$ 0; price $\ge$ 0\par
Membership: end\_date $>$ start\_date; amount\_paid $\ge$ 0; status IN ('ACTIVE', 'CANCELLED')\par
Room: capacity $>$ 0; status IN ('AVAILABLE', 'IN\_MAINTENANCE', 'CLOSED')\par
Machine\_Type: cert\_validity\_months $>$ 0\par
Machine: status IN ('AVAILABLE', 'IN\_MAINTENANCE', 'OUT\_OF\_ORDER', 'RETIRED')\par
Certification: expiry\_date $>$ issue\_date; issued\_by $\ne$ member\_id; status IN ('ACTIVE', 'REVOKED')\par
Reservation: end\_time $>$ start\_time; attendee\_count $>$ 0; status IN ('CONFIRMED', 'CANCELLED', 'COMPLETED', 'NO\_SHOW'); reservation\_type = 'ROOM' with room\_id and attendee\_count NOT NULL and machine\_id NULL, or 'MACHINE' with machine\_id NOT NULL and room\_id and attendee\_count NULL\par
Workshop: end\_time $>$ start\_time; capacity $>$ 0; fee $\ge$ 0; status IN ('SCHEDULED', 'CANCELLED', 'COMPLETED')\par
Workshop\_Instructor: role IN ('LEAD', 'ASSISTANT')\par
Workshop\_Registration: attendance\_status IN ('REGISTERED', 'ATTENDED', 'NO\_SHOW', 'CANCELLED')\par
Incident: severity IN ('LOW', 'MEDIUM', 'HIGH', 'CRITICAL'); status = 'OPEN' with resolved\_at NULL, or 'RESOLVED' with resolved\_at $\ge$ occurred\_at and resolution\_notes not empty\par
Incident\_Member: involvement\_role IN ('INJURED', 'RESPONSIBLE', 'WITNESS')\par
\end{multicols}
\vspace{-6pt}
\rul{Deferred CHECK (at COMMIT)} Person: role\_count $\ge$ 1; Workshop: lead\_count = 1; Incident: room\_id NOT NULL or involvement\_count $>$ 0.
\end{document}
"""

if __name__ == "__main__":
    main()
