-- The owner's own account was made when Dancer IDs had four digits (DNC-1234); every other account has six. A four-digit
-- ID can be guessed in 10 000 tries, and the dancer search finds a person by it. The one old account gets a six-digit ID
-- like the others (generate_dancer_code picks a free one). Nothing else stores the ID: connections point at the account.
update public.profiles set dancer_code = public.generate_dancer_code() where dancer_code !~ '^DNC-[0-9]{6}$';
