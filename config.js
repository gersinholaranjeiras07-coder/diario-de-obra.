update public.perfis set papel = 'admin'
where id = (select id from auth.users where email = 'obras8@artechba.com.br');
