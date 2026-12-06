# Moja kujnica – kako da je pustiš na internet

Ovo radiš samo jednom, za oko pola sata. Treba ti nalog na dva besplatna servisa:
**Supabase** čuva naloge, recepte i slike, a **Netlify** prikazuje sajt.

## 1. Supabase (baza i nalozi)

1. Otvori https://supabase.com, klikni **Start your project** i napravi nalog.
2. Klikni **New project**:
   - Name: `moja-kujnica`
   - Database Password: izmisli jaku šifru i sačuvaj je
   - Region: **Central EU (Frankfurt)**
3. Kad se projekat napravi (par minuta), otvori levo **SQL Editor** → **New query**.
4. Otvori fajl `supabase.sql` iz ovog foldera, kopiraj ceo tekst, nalepi ga i klikni **Run**.
   Treba da piše „Success“.
5. Otvori **Project Settings** → **API** (ili **Data API**) i kopiraj dve stvari:
   - **Project URL** (izgleda kao `https://abcdxyz.supabase.co`)
   - ključ **anon public**
6. Otvori fajl `config.js` u ovom folderu i nalepi ih između navodnika:

   ```js
   window.MK_CONFIG = {
     url: 'https://abcdxyz.supabase.co',
     key: 'eyJhbGciOi...'
   };
   ```

   Ključ „anon public“ sme da bude javan. Nikada ne lepi ključ koji se zove **service_role**.

## 2. Netlify (sajt)

1. Otvori https://app.netlify.com/drop i napravi nalog.
2. Prevuci **ceo folder `kuvar`** na stranicu.
3. Dobićeš adresu, na primer `https://neko-ime.netlify.app`. U **Site configuration → Change site name**
   možeš da je promeniš u nešto lepše, na primer `moja-kujnica.netlify.app`.

## 3. Poveži ih

U Supabase otvori **Authentication** → **URL Configuration**:
- **Site URL**: tvoja Netlify adresa
- **Redirect URLs**: dodaj istu adresu

Bez ovoga linkovi iz mejlova (potvrda naloga, nova šifra) ne vode na tvoj sajt.

## 4. Proba

1. Otvori svoj sajt, klikni **Prijava** → **Novi nalog**.
2. Potvrdi nalog preko mejla i prijavi se.
3. Klikni **Uredi naslovnu**: daj knjizi ime, izaberi boju i napravi svog avatara.
4. Dodaj jedan recept i probaj pretragu. Sa drugim nalogom sačuvaj taj recept zvezdicom.

## Važno pre nego što pozoveš puno ljudi

Supabase-ov ugrađeni mejl šalje samo nekoliko mejlova na sat, dovoljno za probu.
Kad počne da se registruje više ljudi, poveži besplatan servis za mejlove (npr. Resend ili Brevo)
u **Authentication → Emails → SMTP Settings**. Javi mi kad dođeš do toga i proći ćemo to zajedno.

## Kad nešto izmenim

Na Netlify-u otvori svoj sajt → **Deploys** i ponovo prevuci folder `kuvar`. Recepti i nalozi ostaju,
jer su u Supabase-u.
