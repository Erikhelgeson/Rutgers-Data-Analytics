--Data Cleaning and workshop setup
/*
ALTER TABLE "wk6-wkshop-branches" RENAME TO branches;
ALTER TABLE "wk6-wkshop-patrons" RENAME TO patrons;
ALTER TABLE "wk6-wkshop-genres" RENAME TO genres;
ALTER TABLE "wk6-wkshop-authors" RENAME TO authors;
ALTER TABLE "wk6-wkshop-books" RENAME TO books;
ALTER TABLE "wk6-wkshop-loans" RENAME TO loans;
*/

--2 Dtabase Setup Notes
--1)VARCHAR: Because I am using SQLite, I left the VARCHAR as TEXT for the schema
--2)DATE: Since the dates are formatted in YYYY-MM-DD, I formatted all date columns as TEXT.

--Checks
--1)Different location branch_IDs even when the city is the same
SELECT branch_id,address,city,
COUNT(*) OVER (PARTITION BY city) AS branches_in_city
FROM branches;
--2)Does patron's branch_id match all existing branches (<=8)?
SELECT patron_id, branch_id FROM patrons
WHERE branch_id NOT IN (SELECT branch_id FROM branches)
OR branch_id IS NULL;
--3)Do the descriptions match?
SELECT genre_name,description FROM genres
WHERE genre_id = 7;
--4)Did authors' birth dates import as whole numbers?
SELECT TYPEOF(birth_year) FROM authors
LIMIT 5;
--5)Are all book_id and isbn numbers unique?
SELECT COUNT(*) AS "Total_Books", COUNT(DISTINCT isbn) AS "Unique_ISBNs", COUNT(DISTINCT book_id) AS "Unique_Book_IDs"
FROM books;
--6)Shows when there are and aren't return dates
SELECT loan_id, return_date
FROM loans
WHERE loan_id IN (10005, 10006);

--PART 1
--Task 1) Basic Selection: Retrieve the titles and publication years of all books published after 2000, ordered by publication year (newest first).
SELECT title,publication_year FROM books
WHERE publication_year > 2000
ORDER BY publication_year DESC;

--Task 2) Filtering: Find all books with more than 5 copies owned in the fiction genre (genre_id = 1).
SELECT books.title, genres.genre_name, books.copies_owned FROM books
JOIN genres ON books.genre_id = genres.genre_id
WHERE books.genre_id = 1 AND books.copies_owned > 5;
/*
Results (2 books):
Animal Farm, Fiction, 6
The Old Man and the Sea, Fiction, 6
*/

--Task 3) Pattern Matching: List all books whose titles contain the word "History".
SELECT title
FROM books
WHERE title LIKE '%History%';

--Task 4) JOIN Operations: Display loan information (loan_id, checkout_date, due_date) along with patron details (first_name, last_name, email) for all loans made in January 2023.
SELECT loans.loan_id, loans.checkout_date, loans.due_date, patrons.first_name, patrons.last_name, patrons.email
FROM loans
JOIN patrons ON patrons.patron_id = loans.patron_id
WHERE SUBSTR(loans.checkout_date,1,4)= '2023' AND SUBSTR(loans.checkout_date,6,2) = '01';

--Task 5) Multi-table JOIN: Show book details (title, author's full name, genre_name) for each loan, along with the checkout_date and due_date.
SELECT loans.loan_id, books.title, authors.first_name||' '||authors.last_name AS "Author_Full_Name", genres.genre_name, loans.checkout_date, loans.due_date
FROM loans
JOIN books ON books.book_id = loans.book_id
JOIN authors ON authors.author_id = books.author_id
JOIN genres ON genres.genre_id = books.genre_id;

--Task 6) Self JOIN: Find pairs of patrons who live in the same city. Show both patrons' names and their city.
SELECT patrons_1.first_name||' '||patrons_1.last_name AS "patron_name_1", patrons_2.first_name||' '||patrons_2.last_name AS patron_name_2,patrons_2.city AS "city"
FROM patrons AS patrons_1
JOIN patrons AS patrons_2 ON patrons_1.city = patrons_2.city
WHERE patrons_1.patron_id < patrons_2.patron_id
ORDER BY city ASC;

--Task 7) Multi-table JOIN with filtering: Find all fiction books (genre_id = 1) that have been borrowed, along with the patron name and the branch where they were borrowed from.
SELECT books.book_id, books.title, patrons.first_name||' '||patrons.last_name AS "patron_name", branches.branch_name
FROM books
JOIN loans ON books.book_id = loans.book_id
JOIN patrons ON loans.patron_id = patrons.patron_id
JOIN branches ON loans.branch_id = branches.branch_id
WHERE books.genre_id = 1;

--PART 2
--Task 8) COUNT aggregation: Count the number of books in each genre category.
SELECT genres.genre_id, genres.genre_name, COUNT(books.book_id) AS "Total Books"
FROM genres
LEFT JOIN books ON genres.genre_id = books.genre_id
GROUP BY genres.genre_id, genres.genre_name;
/*
Results (8 genres):
1, Fiction, 8
2, Non-fiction, 5
3, Science Fiction, 1
4, Mystery, 3
5, Fantasy, 2
6, Biography, 1
7, History, 0
8, Poetry, 0
*/

--Task 9) Multiple aggregations: Calculate the average, minimum, and maximum loan duration (days between checkout and return) for each library branch. Include only returned books.
SELECT branches.branch_name, AVG(JULIANDAY(loans.return_date) - JULIANDAY(loans.checkout_date)) AS "Average_Loan_Duration",
MIN(JULIANDAY(loans.return_date) - JULIANDAY(loans.checkout_date)) AS "Minimum_Loan_Duration",
MAX(JULIANDAY(loans.return_date) - JULIANDAY(loans.checkout_date)) AS "Maximum_Loan_Duration"
FROM loans
JOIN branches ON loans.branch_id = branches.branch_id
--Exclude books that have not been returned
WHERE loans.return_date != ''
GROUP BY branches.branch_id, branches.branch_name
ORDER BY branches.branch_id ASC;

--Task 10) Conditional aggregation: Find patrons with overdue books (due_date < CURRENT_DATE and return_date = ' '), along with the count of overdue books they have.
SELECT patrons.patron_id, patrons.first_name||' '||patrons.last_name AS "patron_name", COUNT(loans.loan_id) AS "Overdue_Books"
FROM loans
JOIN patrons ON loans.patron_id = patrons.patron_id
WHERE loans.due_date < CURRENT_DATE AND loans.return_date = ''
GROUP BY patrons.patron_id, patrons.first_name, patrons.last_name
ORDER BY Overdue_Books DESC;

--Task 11) Time-based analysis: Analyze monthly borrowing trends. Show the year, month, number of loans, and number of unique patrons for each month.
SELECT SUBSTR(checkout_date,1,4) AS "Year", SUBSTR(checkout_date,6,2) AS "Month", COUNT(loan_id) AS "Total_Loans", COUNT(DISTINCT patron_id) AS "Unique_Patrons"
FROM loans
GROUP BY Year, Month
ORDER BY Year ASC, Month ASC;
/*
Results (3 months):
2023, 01, 7 loans, 7 unique patrons
2023, 02, 11 loans, 11 unique patrons
2023, 03, 12 loans, 12 unique patrons
*/

--PART 3: Discussion Questions

/*
Question 1: In our library database, we track which branch a book was borrowed from, but books can exist at multiple branches. How would you modify the schema to track the actual inventory at each branch?

Answer:
In books, I would include 3 additonal "branch" columns labeled branch_1, branch_2, branch_3, and two additional "copies" columns that would show the location and number of copies of every book in the library system.
The branch with the most copies would be the first column, for every book, and no other change would need to be made to the schema.

Potential problem: A problem could arise if there was a book that existed in more than 3 branches at once. If this were the case, it may be necessary to create an entirely seperate table containing book_id, branch_id and copies, which could be cross-referenced to find that information.
*/

/*
Question 2: Based on the provided data model, what business questions could library administrators answer using SQL queries that we haven't covered in our exercise?

Answer:
1) Replacement costs: What is the average cost to replace a book that is not returned, and how many books are lost each year?
2) Optimize by Author: Which authors are represent the most loans and copies owned? How much would it cost to obtain the rights to sell more of these authors' popular books?
3) Location synergies: Which two Springfield locations have the lowest traffic (by book loans) and what would the cost and cost savings be of consolidating these two locations?
*/

/*
Question 3: How would you extend this schema to track additional patron interactions, such as reserved books, late fees, or participation in library programs?

Answer:
I would include a new table labeled "financial_transactions" to track all COGS and revenue.
The columns would include: loan_id, patron_id, book_id, branch_id, transaction_type (Late fee payment, book sale, book acquisition), checkout_date, and amount.
The revenue would be an integer, and the costs would start with a "-".
*/

/*
Question 4: For tasks 1-3, how could you combine them into a single, more complex query that finds recent history books with multiple copies?

Answer: See Below.
*/
--A query that finds recent history books with multiple copies.
SELECT books.title, books.publication_year, genres.genre_name, books.copies_owned FROM books
JOIN genres ON books.genre_id = genres.genre_id
WHERE books.publication_year > 2000 AND books.copies_owned > 5 AND books.title LIKE '%History%'
ORDER BY books.publication_year DESC;

/*
Question 5: What performance considerations should be kept in mind when running complex joins and aggregations on large library datasets?

Answer:
Filtering & Grouping: When there are far more rows, queries with ORDER BY and WHERE become more important to shrink the total data to only the relevant fields and analyze the data more quickly.
Avoiding unnecessary JOINs: Only join tables that are truly relevant is important so that we only bring in relevant data to answering the business question.
*/