use ig_clone ;

--  objective  O1 : 1.	Are there any tables with duplicate or missing null values? If so, how would you handle them? --
select * from comments
where id is  null
or comment_text is null
or user_id is null
or photo_id is null
or created_at is null;

select * from follows
where follower_id is null
or followee_id is  null
or created_at is null;

select * from likes
where user_id is null
or photo_id is null
or created_at is null;

select * from photo_tags
where photo_id is null
or tag_id is null ;

select * from photos
where id is null
or image_url is null
or user_id is null
or created_dat is null ;

select * from tags
where  id is null
or tag_name is null
or created_at is null;

select * from users
where id is null 
or username is null
or created_at is null;

-- Duplciate values ---

select * ,count(*) as duplicate_count 
from comments
group by id ,comment_text ,user_id ,photo_id  ,created_at
having count(*) >1; 

select * , count(*) as duplicate_count
from follows
group by follower_id ,followee_id ,created_at
having count(*) >1;

select * ,count(*) as duplicate_count 
from likes
group by user_id . photo_id , created_at 
having count(*) >1;

select * ,count(*) as duplicate_count
from photo_tags
group by  photo_id,tag_id
having count(*)>1 ;

select *, count(*) as duplicate_count from photos
 group by id ,image_url ,user_id ,created_dat
 having count(*) >1;

select * ,count(*) as duplicate_count 
from tags
group by id ,tag_name ,created_at
having count(*) >1 ;

select *,count(*) as duplicate_count
from users
group by id,username,created_at
having count(*)>1 ;

-- objective 2 : What is the distribution of user activity levels (e.g., number of posts, likes, comments) across the user base?--

select u.id as user_id,
username,
count(distinct p.id) as photos_posted,
count(distinct pt.tag_id ) as tags_used,
count(distinct c.photo_id) as comments_made,
count(distinct l.photo_id ) as likes
from users u
left join photos p 
on p.user_id =u.id
left join comments c 
on c.user_id = u.id
left join  likes l 
on l.user_id =u.id
left join photo_tags pt
on pt.photo_id =p.id 
group by user_id , username;

-- objective 03 : Calculate the average number of tags per post (photo_tags and photos tables)-- 

select round(avg(tag_count),2) as avg_tag_per_post
from
(select photo_id ,
count(distinct tag_id ) as tag_count
from photo_tags
group by photo_id 
)rn;

-- objective 04 : Identify the top users with the highest engagement rates (likes, comments) on their posts and rank them -- 

with eng as (
select u.id ,
username ,
p.id as photo_id ,
count(distinct l.user_id ) as likes,
count(distinct c.user_id) as comments
from users u
left join photos p 
on u.id =p.user_id 
join likes l 
on l.photo_id = p.id
join comments c
on c.photo_id =p.id
group by u.id, username , photo_id)

select id,
username ,
(likes+comments) as total_engagement,
dense_rank() over(order by (likes + comments) desc) as rnk
from eng;


--  Objective 05 : Which users have the highest number of followers and followings? -- 
-- Highest No of Followers--
select id ,username ,followers_count
from
(select id , username ,
count(followee_id) as followers_count,
dense_rank() over(order by count(follower_id) desc ) as count_rnk 
from users u 
left join follows f
on u.id =f.followee_id 
group by id , username )rn
where count_rnk =1
order by id;

-- Highest No of followings --
select id,username , followings_count
from
(select id,
username , 
count(followee_id) as followings_count,
dense_rank() over(order by count(followee_id) desc) as count_rnk
from users u
left join follows f
on u.id = f.follower_id
group by id , username
)rn
where count_rnk =1
order by id ;

-- objective 06: Calculate the average engagement rate (likes, comments) per post for each user. -- 
with eng as 
(select 
u.id , 
username,
p.id as photo_id ,
count(distinct l.user_id) as likes,
count(distinct c.user_id) as comments
from users u 
left join photos p 
on u.id = p.user_id
left join likes l 
on l.photo_id =p.id
left join comments c 
on c.photo_id =p.id
group by u.id , username , photo_id )

-- Engagement = (likes+comments) --
-- engagementrate  = engagement((likes+comments)) /count of photo_id)-- 

select id ,username ,
COALESCE(ROUND(SUM(likes + comments) / COUNT(DISTINCT photo_id), 2),0)as avg_engagement 
from eng
group by id,username 
order by avg_engagement desc, id asc;


--  ojective 07 : Get the list of users who have never liked any post (users and likes tables) --

select id ,username 
from users u
left join likes l 
on l.user_id =u.id
group by id ,username 
having count(distinct photo_id) =0;


-- Objective 08 : How can you leverage user-generated content (posts, hashtags, photo tags) to create more personalized and engaging ad campaigns? --
with tag_name as (
select 
l.user_id,
tag_name,
l.photo_id
from likes l
left join photo_tags pt 
on pt.photo_id = l.photo_id
left join tags t 
on pt.tag_id = t.id
),

/* giving tag_category to each tag_name to better understand the user liking */

tag_category as (
select 
id as tag_id,
tag_name,
case 
when tag_name in ('happy', 'smile') then 'joy-emotions'
when tag_name in ('stunning', 'dreamy') then 'aesthetics'
when tag_name in ('delicious', 'food', 'foodie') then 'food'
when tag_name in ('concert', 'party', 'drunk', 'lol', 'fun') then 'party & fun'
when tag_name in ('beauty', 'hair') then 'beauty'
when tag_name in ('landscape', 'sunrise', 'sunset', 'beach') then 'landscape'
when tag_name in ('fashion', 'style') then 'fashion'
when tag_name = 'photography' then 'photography'
else null
end as tag_category
from tags
),

/* counting the no of likes a user did in each category and then ranking it */

likes_per_category as (
select 
user_id,
tag_category,
count(photo_id) as likes_done,
dense_rank() over(partition by user_id order by count(photo_id) desc) as likes_rank
from tag_name tn
join tag_category tc 
on tn.tag_name = tc.tag_name
group by user_id , tag_category 
)

select 
user_id,
tag_category,
likes_done
from likes_per_category
where likes_rank <= 3;

-- Objective 09: Are there any correlations between user activity levels and specific content types
-- (e.g., photos, videos, reels)? How can this information guide content creation and curation strategies? --

-- user upload activity  --

with uploads as (
select u.id user_id , 
u.username ,
count(p.id) as photo_uploads
from users u 
left join photos p 
on u.id =p.user_id
group by user_id , username),

-- Likes per users photos --

likes as(
select u.id user_id ,
username,
count(l.photo_id ) as total_likes
from users u 
left join photos p 
on u.id  = p.user_id 
left join likes l  
on p.id  -l.photo_id
group by user_id , username ),

-- comments per users photos -- 

comments as (
select u.id as user_id,
username , 
count(c.id) as total_comments
from users u 
left join photos p 
on u.id =p.user_id 
left join comments c 
on p.id  = c.photo_id 
group by user_id , username )

 -- for the final output 01 should be combining the uploads , likes and comments--
select u.user_id, u.username , 
photo_uploads,
total_likes,
total_comments 
from uploads u 
join likes l 
on u.user_id = l.user_id
join comments c
on u.user_id = c.user_id;

-- (To run output 02 , just comment the final output 01 query) -- 
-- final output 02 --
-- correlation between no .of uploads and total_engagement --

select distinct photo_uploads,
round(avg(total_likes+total_comments) over(partition by photo_uploads),0) average_engagement
from uploads u 
join likes l 
on u.user_id =c.user_id;

--  Objective 10 :Calculate the total number of likes, comments, and photo tags for each user. --

select user_id ,username ,
sum(likes) likes ,
 sum(comments) comments,
 sum(tags) tags
 from (
 select u.id as user_id , username ,
 p.id as photot_id ,
 count(distinct l.user_id ) as likes,
 count(distinct c.id ) as comments,
 count(distinct pt.tag_id) as tags
 from users u 
 join photos p 
 on u.id = p.user_id 
 join photo_tags pt 
 on p.id = pt.photo_id
join likes l 
on pt.photo_id =l.photo_id
join comments c 
on pt.photo_id = c.photo_id
group by user_id , username, p.id )z
group by user_id , username ;

-- Objective 11: Rank users based on their total engagement (likes, comments, shares) over a month. --

with engagement as (
select 
u.id as user_id,
username,
month(p.created_dat) as month,
year(p.created_dat) as year,
p.id as photo_id,
(count(distinct c.user_id) + count(distinct l.user_id)) as engagement_received
from users u
left join photos p 
on u.id = p.user_id
left join comments c 
on c.photo_id = p.id
left join likes l 
on l.photo_id = p.id
group by 1,2,3,4,5
)

select 
user_id,
username,
year,
month,
sum(engagement_received) as total_engagement,
dense_rank() over(order by sum(engagement_received) desc
) as engagement_rank
from engagement
group by 1,2,3,4;

-- Objective 12 :   Retrieve the hashtags that have been used in posts with the highest average number of likes.
-- Use a CTE to calculate the average likes for each hashtag first.--

with tag_name_and_likes as (
select t.id as tag_id , 
tag_name , pt.photo_id ,
count(distinct l.user_id ) as total_likes,
avg(count(distinct l.user_id )) over(partition by t.id) as avg_likes
from tags t 
left join photo_tags pt 
on t.id =pt.tag_id
join likes l 
on l.photo_id = pt.photo_id
group by tag_id, tag_name ,pt.photo_id)

select distinct tag_id , tag_name 
from tag_name_and_likes
where avg_likes In (select max(avg_likes) from tag_name_and_likes)
order by 1;
 
-- Objective 13: Retrieve the users who have started following someone after being followed by that person --

select f1.follower_id as user1_as_follower,
f1.followee_id as user2_as_following,
f1.created_at as followed_at ,
f2.follower_id as user2_as_follower,
f2.followee_id as user1_as_following , 
f2.created_at as followed_back_at
from follows f1
join follows f2 
on f1.followee_id = f2.follower_id
and f1.follower_id  = f2.followee_id
where f2.created_at < f1.created_at 
order by 1;

--  Based on user engagement and activity levels, which users would you consider the most loyal or valuable? How would you reward or incentivize these users?-- 
-- USERS WHO ARE LIKING AND COMMENTING ON EACH PHOTOS POSTED WHUCH IS GENERALLY RARE FOR REAL USERS TO DO -- 
with bot_users as (
    -- users who liked all photos
select
u.id as user_id,
u.username
from likes l
right join users u
on u.id = l.user_id
group by u.id, u.username
having count(distinct l.photo_id) =(select count(distinct id) from photos)
union
    -- users who commented on all photos
select
u.id as user_id,
u.username
from comments c
right join users u
on u.id = c.user_id
group by u.id, u.username
having count(distinct c.photo_id) =(select count(distinct id) from photos)
),

engagement as (
select
u.id as user_id,
u.username,
p.id as photo_id,
(count(distinct c.user_id) +count(distinct l.user_id)) as engagement_received
from users u
left join photos p
on u.id = p.user_id
left join comments c
on c.photo_id = p.id
left join likes l 
on l.photo_id = p.id
group by u.id, u.username, p.id
),

activity as (
select
u.id as user_id,
u.username,
(count(distinct c.photo_id) +count(distinct l.photo_id)) as total_activity
from users u
left join comments c
on c.user_id = u.id
left join likes l 
on l.user_id = u.id
group by u.id,u.username
),

ranked_users as (
select
e.user_id,
e.username,
sum(e.engagement_received) as total_engagement, 
a.total_activity,
dense_rank() over (order by ( sum(e.engagement_received) + a.total_activity )desc )as activity_engagement_rank,
count(*) over() as total_users
from engagement e
join activity a
on e.user_id = a.user_id
where e.user_id not in (select user_id from bot_users)
group by e.user_id, e.username, a.total_activity
)

select
user_id,
username,
total_engagement,
total_activity
from ranked_users
where activity_engagement_rank <=(0.15 * total_users);



 -- 2.For inactive users, what strategies would you recommend to re-engage them and encourage them to start posting or engaging again?*/
-- Categories users as 'Active' & 'Inactive users-- 

with user_category as (
select u.id,
username,
case
when p.id is null then 'inactive user'
else 'active user'
end as user_category
from users u
left join photos p
on u.id = p.user_id
)
select
    id,
    username
from user_category
where user_category = 'inactive user';

-- 3.	Which hashtags or content topics have the highest engagement rates? How can this information guide content strategy and ad campaigns? --

SELECT
t.tag_name , 
count(*) as total_used 
from photo_tags pt 
join tags t 
on pt.tag_id =t.id
group by t.id 
order by total_used desc 
limit 5;

-- 4.	Are there any patterns or trends in user engagement based on demographics (age, location, gender) --
--  or posting times? How can these insights inform targeted marketing campaigns?--
with tag as (
select
u.id as user_id,
username,
year(u.created_at) as joining_year,
t.tag_name
from users u
left join photos p
on u.id = p.user_id
join photo_tags pt
on p.id = pt.photo_id
join tags t
on pt.tag_id = t.id
),
tag_ranking as (
select
joining_year,
tag_name,
count(user_id) as user_count,
dense_rank() over (partition by joining_year order by count(user_id) desc) as tag_ranking
from tag
group by joining_year, tag_name
)
select
joining_year,
tag_name,
user_count
from tag_ranking
where tag_ranking <= 5;


-- 5.	Based on follower counts and engagement rates, which users would be ideal candidates for influencer marketing campaigns --
-- How would you approach and collaborate with these influencers?--
-- FOLLOWER COUNT OF EACH USER--

with followers as (
select u.id as user_id , username , 
count(follower_id ) as follower_count 
from users u 
left join follows f 
on u.id = f.followee_id 
group by user_id , username ),

engagement as (
select u.id as user_id , username , 
p.id as photo_id ,
(count(distinct c.user_id ) + count(distinct l.user_id )) as engagement_received 
from users u 
left join photos p 
on u.id = p.user_id
left join comments c 
on c.photo_id = p.id 
left join likes l 
on l.photo_id = p.id 
group by user_id , username , photo_id ),

influencers as (
select f.user_id ,
f.username ,
follower_count , 
(sum( engagement_received) / follower_count) as avg_engagement_rate 
from followers f 
join engagement e 
on f.user_id = e.user_id 
group by user_id , username , follower_count )

select * from influencers 
order by follower_count desc , avg_engagement_rate desc 
limit 5 ;

 -- 6.Based on user behavior and engagement data, how would you segment the user base for targeted marketing campaigns or personalized recommendations? --
-- ENGAGEMENT RECIEVED BY EACH USER -- 

with engagement as (
select u.id as user_id
,username
,p.id as photo_id
,(count(distinct c.user_id)+ count(distinct l.user_id)) as engagement_received
from users u
left join photos p on u.id=p.user_id
left join comments c on c.photo_id=p.id
left join likes l on l.photo_id=p.id
group by 1,2,3
),

-- activity of each user --
activity as(
select u.id as user_id,
username,
(count(distinct c.photo_id)+count(distinct l.photo_id)) as total_activity
from users u
left join comments c on c.user_id=u.id
left join likes l on l.user_id=u.id
group by 1,2
), 

-- categorising user on engagement and activity status --
user_segment as(
select e.user_id,
e.username,
sum(engagement_received) engagement_received,
total_activity,
case
when total_activity = 0 then 'no activity'
when total_activity >= 250 then 'high activity'
when total_activity < 150 then 'low activity'
when total_activity between 150 and 250 then 'moderate activity'
end as activity_category, 
case
when sum(engagement_received) = 0 then 'no engagement'
when sum(engagement_received) >= 300 then 'high engagement'
when sum(engagement_received) < 200 then 'low engagement'
when sum(engagement_received) between 200 and 300 then 'moderate engagement'
end as engagement_category
from engagement e
join activity a
on e.user_id=a.user_id
group by 1,2,4
)
-- main query --

select user_id,
username,
engagement_received,
total_activity,
concat(activity_category,' ', engagement_category) user_category
from user_segment;



-- 8.how can you use user activity data to identify potential brand ambassadors or advocates who could help promote instagram's initiatives or events?--

 
with followers as (
select 
u.id as user_id,
u.username,
count(f.follower_id) as follower_count
from users u
left join follows f
on u.id = f.followee_id
group by u.id, u.username
),

engagement as (
select 
u.id as user_id,
u.username,
p.id as photo_id,
(count(distinct c.user_id) + count(distinct l.user_id)
) as engagement_received
from users u
left join photos p
on u.id = p.user_id
left join comments c
on c.photo_id = p.id
left join likes l
on l.photo_id = p.id
group by u.id, u.username, p.id
)

select 
f.user_id,f.username,
f.follower_count,
sum(e.engagement_received) as total_engagement
from followers f
join engagement e
on f.user_id = e.user_id
where f.follower_count = (select max(follower_count)from followers)
group by f.user_id,f.username,f.follower_count
order by total_engagement desc
limit 4;
 
 
 















