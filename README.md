Difficultés rencontrées & Résolution
1. Problème : GitHub refuse le push à cause d’un fichier > 100 Mo
Lors du premier push, GitHub a rejeté l’opération avec l’erreur :

Code
File terraform-provider-azurerm_v4.68.0_x5.exe is 231.89 MB; this exceeds GitHub's file size limit of 100.00 MB
Cause :  
Terraform télécharge automatiquement les providers dans le dossier .terraform/.
Ce dossier ne doit jamais être versionné, car il contient des exécutables lourds.

Solution appliquée :

Suppression du dossier .terraform du projet

Ajout d’un .gitignore pour exclure .terraform/, .tfstate, .exe, etc.

Nettoyage complet de l’historique Git pour supprimer le fichier lourd déjà enregistré
via :

Code
git filter-branch --force --index-filter "git rm --cached --ignore-unmatch <chemin-du-fichier>" --prune-empty --tag-name-filter cat -- --all
Push forcé de l’historique propre :

Code
git push origin --force --all
Résultat :  
Le dépôt est propre, léger, conforme aux bonnes pratiques Terraform, et GitHub accepte le push.

2. Problème : Git ne détecte pas l’identité de l’utilisateur
Erreur rencontrée :

Code
fatal: unable to auto-detect email address
Cause :  
Git n’avait pas encore été configuré sur la machine.

Solution appliquée :

Code
git config --global user.name "Serge"
git config --global user.email "ton-email"
Résultat :  
Les commits sont correctement signés et Git fonctionne normalement.

3. Problème : “src refspec main does not match any”
Erreur rencontrée :

Code
error: src refspec main does not match any
Cause :  
Aucun commit n’avait encore été créé → donc aucune branche main n’existait.

Solution appliquée :

Code
git add .
git commit -m "Initial commit"
git branch -M main
Résultat :  
La branche main existe et peut être poussée vers GitHub.

4. Problème : GitHub demande une authentification via navigateur
Message :

Code
info: please complete authentication in your browser...
Cause :  
Git Credential Manager demande une authentification GitHub.

Solution appliquée :

Connexion via navigateur

Autorisation de Git Credential Manager

Reprise du push

Résultat :  
Authentification réussie, push autorisé.

5. Problème : GitHub refuse le push malgré le nettoyage local
Même après suppression du dossier .terraform, GitHub refusait encore le push.

Cause :  
Le fichier lourd était toujours présent dans l’historique Git, même s’il n’était plus dans le dossier.

Solution appliquée :  
Nettoyage complet de l’historique avec filter-branch puis push forcé.

Résultat :  
Historique propre, push accepté, dépôt opérationnel.
