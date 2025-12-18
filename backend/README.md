# Backend SunuNatt - API PHP/MySQL

## Installation

### Prérequis
- XAMPP installé avec Apache et MySQL
- PHP 7.4 ou supérieur

### Configuration

1. **Démarrer XAMPP**
   - Ouvrir XAMPP Control Panel
   - Démarrer Apache et MySQL

2. **Créer la base de données**
   - Ouvrir phpMyAdmin (http://localhost/phpmyadmin)
   - Créer une nouvelle base de données nommée `sununatt_db`
   - Importer le fichier `database/schema.sql`
   
   OU exécuter directement:
   ```bash
   mysql -u root -p < database/schema.sql
   ```

3. **Configurer le backend**
   - Copier le dossier `backend` dans `C:\xampp\htdocs\`
   - Ou créer un lien symbolique
   - Vérifier que `config/config.php` contient les bonnes informations de connexion

4. **Tester l'API**
   - Ouvrir http://localhost/backend/api/auth.php
   - Vous devriez voir une erreur JSON (normal, car aucune requête POST)

## Endpoints API

### Base URL
```
http://localhost/backend/api/
```

### Authentication (`auth.php`)

#### 1. Vérifier le token Firebase
```http
POST /backend/api/auth.php/verify-token
Authorization: Bearer <firebase_token>
```

#### 2. Définir le PIN
```http
POST /backend/api/auth.php/set-pin
Content-Type: application/json

{
  "user_id": 1,
  "pin": "1234"
}
```

#### 3. Vérifier le PIN
```http
POST /backend/api/auth.php/verify-pin
Content-Type: application/json

{
  "user_id": 1,
  "pin": "1234"
}
```

#### 4. Récupérer le profil
```http
GET /backend/api/auth.php/profile/1
```

#### 5. Mettre à jour le profil
```http
POST /backend/api/auth.php/update-profile
Content-Type: application/json

{
  "user_id": 1,
  "name": "Nom Complet",
  "email": "email@example.com"
}
```

## Structure des fichiers

```
backend/
├── api/
│   └── auth.php          # Endpoints d'authentification
├── config/
│   ├── config.php        # Configuration générale
│   └── database.php      # Connexion à la base de données
├── controllers/
│   └── AuthController.php # Contrôleur d'authentification
├── models/
│   └── User.php          # Modèle utilisateur
├── database/
│   └── schema.sql        # Schéma de la base de données
└── README.md             # Ce fichier
```

## Sécurité

⚠️ **Important pour la production:**
1. Changer `JWT_SECRET` dans `config/config.php`
2. Implémenter la vérification réelle des tokens Firebase avec Firebase Admin SDK
3. Ajouter une validation HTTPS
4. Limiter les requêtes (rate limiting)
5. Ajouter des logs d'audit

## Prochaines étapes

- [ ] Implémenter les endpoints pour les tontines
- [ ] Ajouter la gestion des membres
- [ ] Créer les endpoints pour les transactions
- [ ] Implémenter Firebase Admin SDK pour la vérification des tokens
