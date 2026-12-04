create table issues (
    id          bigserial primary key,
    title       varchar(200) not null,
    description text,
    created_at  timestamptz  not null default now()
);
