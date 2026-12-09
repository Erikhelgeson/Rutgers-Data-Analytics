--Data Cleaning and workshop setup
ALTER TABLE "wk6-wkshop-branches" RENAME TO branches;
ALTER TABLE "wk6-wkshop-patrons" RENAME TO patrons;
ALTER TABLE "wk6-wkshop-genres" RENAME TO genres;
ALTER TABLE "wk6-wkshop-authors" RENAME TO authors;
ALTER TABLE "wk6-wkshop-books" RENAME TO books;
ALTER TABLE "wk6-wkshop-loans" RENAME TO loans;

--Checks
--1)Different location branch_IDs even when the city is the same
SELECT branch_id,address,city,
COUNT(*) OVER (PARTITION BY city) AS branches_in_city
FROM branches;
--2)Does patron's branch_id match all existing branches (<=8)?
SELECT patron_id,MAX(branch_id) FROM patrons;
--3)Do the descriptions match?
SELECT genre_name,description FROM genres
WHERE genre_id = 7;
--4)Did authors' birth dates import as whole numbers?
SELECT TYPEOF(birth_year) FROM authors
LIMIT 5;
--5)Are all book_id and isbn numbers unique?
SELECT COUNT(*),COUNT(isbn) FROM books;
SELECT COUNT(*),COUNT(book_ID) FROM books;
--6)Shows when there are and aren't return dates
SELECT loan_id, return_date
FROM loans
WHERE loan_id IN (10005, 10006);

--PART 1
--Task 1: Basic Selection: Retrieve the titles and publication years of all books published after 2000, ordered by publication year (newest first).