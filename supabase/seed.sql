-- Base fictícia e mínima para desenvolvimento. Não contém dados pessoais reais.
with store as (
 insert into public.stores(name,slug,timezone) values ('Padaria Itapoã','padaria-itapoa','America/Sao_Paulo')
 on conflict(slug) do update set name=excluded.name returning id
)
insert into public.categories(store_id,name,sort_order)
select store.id, seed.name, seed.sort_order from store cross join (values
 ('Bolos tradicionais',1),('Bolos de aniversário',2),('Bolos personalizados',3),
 ('Bolos gourmet',4),('Bolos caseiros',5),('Bolos comemorativos',6)
) as seed(name,sort_order)
on conflict(store_id,name) do nothing;
