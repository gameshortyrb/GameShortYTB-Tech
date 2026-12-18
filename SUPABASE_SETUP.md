# Configurer la connexion client et administrateur

Le site est servi comme une page statique. Supabase fournit l’authentification,
la base de données et les règles qui séparent les comptes clients de
l’administration.

1. Créez un projet gratuit sur [supabase.com](https://supabase.com/).
2. Dans **SQL Editor**, ouvrez `supabase-setup.sql`, exécutez tout le script.
3. Dans **Project Settings → API**, copiez le Project URL et la clé `anon`
   (aussi nommée clé publique / publishable key). Ne copiez jamais la clé
   `service_role`.
4. Dans `index.html`, remplacez `https://VOTRE-PROJET.supabase.co` et
   `VOTRE_CLE_PUBLIQUE_SUPABASE` par ces deux valeurs.
5. Dans **Authentication → URL Configuration**, ajoutez l’URL GitHub Pages du
   site aux URLs autorisées. Activez la confirmation des e-mails si souhaité.
6. Après publication, créez un compte depuis **Connexion → Créer un compte**.
   Une fois ce compte présent dans `profiles`, définissez-le comme administrateur
   dans le SQL Editor en remplaçant son adresse e-mail :

   ```sql
   update public.profiles
   set role = 'admin'
   where email = 'votre-adresse@example.com';
   ```

Les clients peuvent s’inscrire, envoyer des demandes et consulter leur état
ainsi que la réponse/devis. L’administration voit toutes les demandes et peut
mettre à jour leur état, le montant TTC et les notes. Les politiques RLS du
script SQL empêchent un compte client de lire ou modifier les demandes d’autrui.

La clé `anon` est prévue pour être utilisée dans le navigateur; les permissions
sont imposées par les règles RLS. Ne publiez jamais de clé `service_role`.
