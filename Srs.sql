drop database if exists social_network;
create database social_network;
use social_network;

create table users (
    user_id int auto_increment primary key,
    username varchar(50) not null unique,
    password varchar(255) not null,
    email varchar(100) not null unique,
    created_at datetime default current_timestamp
);

create table posts (
    post_id int auto_increment primary key,
    user_id int not null,
    content text not null,
    created_at datetime default current_timestamp,
    foreign key (user_id) references users(user_id)
);

create table comments (
    comment_id int auto_increment primary key,
    post_id int not null,
    user_id int not null,
    content text not null,
    created_at datetime default current_timestamp,
    foreign key (post_id) references posts(post_id),
    foreign key (user_id) references users(user_id)
);

create table friends (
    user_id int not null,
    friend_id int not null,
    status varchar(20) check (status in ('pending','accepted')),
    primary key (user_id, friend_id),
    foreign key (user_id) references users(user_id),
    foreign key (friend_id) references users(user_id)
);

create table likes (
    user_id int not null,
    post_id int not null,
    primary key (user_id, post_id),
    foreign key (user_id) references users(user_id),
    foreign key (post_id) references posts(post_id)
);

create index idx_users_username on users(username);
create index idx_posts_user on posts(user_id);
create index idx_posts_user_created on posts(user_id, created_at);
create index idx_likes_post on likes(post_id);

create view vw_public_users as
select user_id, username, created_at
from users;

create view vw_recent_posts as
select p.post_id, p.content, p.created_at, u.username
from posts p
join users u on p.user_id = u.user_id
where p.created_at >= date_sub(now(), interval 7 day);

create view vw_top_posts as
select p.post_id, p.content, count(l.user_id) as total_likes
from posts p
left join likes l on p.post_id = l.post_id
group by p.post_id, p.content
order by total_likes desc
limit 5;

create view vw_post_comments as
select c.post_id, c.content, u.username, c.created_at
from comments c
join users u on c.user_id = u.user_id;

create view vw_post_likes as
select post_id, count(*) as like_count
from likes
group by post_id;

delimiter $$

create procedure sp_create_post(
    in p_user_id int,
    in p_content text
)
begin
    if exists (select 1 from users where user_id = p_user_id) then
        insert into posts(user_id, content)
        values (p_user_id, p_content);
    else
        signal sqlstate '45000';
    end if;
end$$

create procedure sp_count_posts(
    in p_user_id int,
    out p_total int
)
begin
    select count(*) into p_total
    from posts
    where user_id = p_user_id;
end$$

create procedure sp_add_friend(
    in p_user_id int,
    in p_friend_id int
)
begin
    if p_user_id <> p_friend_id then
        insert into friends(user_id, friend_id, status)
        values (p_user_id, p_friend_id, 'pending');
    else
        signal sqlstate '45000';
    end if;
end$$

create procedure sp_suggest_friends(
    in p_user_id int,
    inout p_limit int
)
begin
    select u.user_id, u.username
    from users u
    where u.user_id <> p_user_id
    limit p_limit;
end$$

create procedure sp_add_comment(
    in p_user_id int,
    in p_post_id int,
    in p_content text
)
begin
    if exists (select 1 from users where user_id = p_user_id)
       and exists (select 1 from posts where post_id = p_post_id) then
        insert into comments(user_id, post_id, content)
        values (p_user_id, p_post_id, p_content);
    else
        signal sqlstate '45000';
    end if;
end$$

create procedure sp_like_post(
    in p_user_id int,
    in p_post_id int
)
begin
    if not exists (
        select 1 from likes
        where user_id = p_user_id
        and post_id = p_post_id
    ) then
        insert into likes(user_id, post_id)
        values (p_user_id, p_post_id);
    end if;
end$$

create procedure sp_search_social(
    in p_option int,
    in p_keyword varchar(100)
)
begin
    if p_option = 1 then
        select user_id, username
        from users
        where username like concat('%', p_keyword, '%');
    elseif p_option = 2 then
        select post_id, content
        from posts
        where content like concat('%', p_keyword, '%');
    else
        signal sqlstate '45000';
    end if;
end$$

delimiter ;
