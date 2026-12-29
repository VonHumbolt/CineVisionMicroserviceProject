-- Sample movies for the demo. movieService must have started once before,
-- because it creates the tables. Safe to run again: it only fills an empty
-- database.
--   docker compose exec -T postgres psql -U postgres -d cine_vision < db/seed.sql
--
-- A movie appears on the site only if it has a category, a director and an
-- image. "In cinemas": is_display = true and a past date. "Coming soon":
-- is_display = false and a future date.
-- The movies are Blender open movies, which are free to share.
\set ON_ERROR_STOP on
BEGIN;

CREATE TEMP TABLE sample (
    name text, descr text, minutes int, released timestamp, display boolean,
    category text, director text, image text, trailer text
) ON COMMIT DROP;

INSERT INTO sample VALUES
('Big Buck Bunny', 'A giant rabbit takes revenge on three rodents who bully the small animals of the forest.',
 10, '2008-04-10', true, 'Comedy', 'Sacha Goedegebure', '/posters/big-buck-bunny.svg', 'https://www.youtube.com/embed/aqz-KE-bpKQ'),
('Sintel', 'A lonely young woman searches the world for the baby dragon she once saved.',
 15, '2010-09-27', true, 'Fantasy', 'Colin Levy', '/posters/sintel.svg', 'https://www.youtube.com/embed/eRsGyueVLvQ'),
('Tears of Steel', 'A group of warriors and scientists in Amsterdam tries to save the world from robots.',
 12, '2012-09-26', true, 'Science fiction', 'Ian Hubert', '/posters/tears-of-steel.svg', 'https://www.youtube.com/embed/R6MlUcmOul8'),
('Cosmos Laundromat', 'A sheep who has lost all hope meets a strange salesman who offers him any life he wants.',
 12, '2015-08-10', true, 'Fantasy', 'Mathieu Auvray', '/posters/cosmos-laundromat.svg', 'https://www.youtube.com/embed/Y-rmzh0PI3c'),
('Spring', 'A shepherd girl and her dog face ancient spirits to bring the spring back.',
 8, now() + interval '60 days', false, 'Fantasy', 'Andy Goralczyk', '/posters/spring.svg', 'https://www.youtube.com/embed/WhWc3b3KhnY'),
('Agent 327: Operation Barbershop', 'A secret agent walks into a barbershop in Amsterdam that hides a trap.',
 4, now() + interval '90 days', false, 'Comedy', 'Colin Levy', '/posters/agent-327.svg', 'https://www.youtube.com/embed/mN0zPOpADL4');

-- Do nothing if there are movies already
DELETE FROM sample WHERE EXISTS (SELECT 1 FROM movie);

INSERT INTO category (category_name) SELECT DISTINCT category FROM sample;
INSERT INTO director (director_name) SELECT DISTINCT director FROM sample;

INSERT INTO movie (movie_name, description, duration, release_date, is_display,
                   movie_trailer_url, category_id, director_id)
SELECT s.name, s.descr, s.minutes, s.released, s.display, s.trailer,
       (SELECT min(category_id) FROM category WHERE category_name = s.category),
       (SELECT min(director_id) FROM director WHERE director_name = s.director)
FROM sample s;

INSERT INTO movie_image (image_url, movie_movie_id)
SELECT s.image, m.movie_id FROM sample s JOIN movie m ON m.movie_name = s.name;

COMMIT;
SELECT count(*) AS movies FROM movie;
