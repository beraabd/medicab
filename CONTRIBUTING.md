# Contribuer à MediCAB

Règle d’or (cahier §12) : **rien n’entre dans `main` sans pull request, pipeline vert et une relecture approuvée.** Personne ne pousse directement sur `main`, pas même le propriétaire du dépôt.

## 1. Une seule fois : préparer son poste

```bash
git clone https://github.com/beraabd/medicab.git medicab
cd medicab
git config user.name  "Prénom Nom"
git config user.email "adresse-de-votre-compte-github@exemple.com"   # sinon vos commits ne vous sont pas attribués
git config core.autocrlf input                                        # fins de ligne LF (Windows)
python -m pip install pre-commit
make hooks                                                            # lint + format + gitleaks + format des messages
```

> Vérifiez que l’e-mail est bien listé dans GitHub → Settings → Emails. Sinon vos commits apparaissent sans avatar et ne comptent pas dans vos contributions.

## 2. Le cycle d’une modification

```bash
git switch main
git pull                                    # partir de la dernière version
git switch -c feat/EF-27-controle-disponibilite
# … travailler …
make check-fast                             # vérification rapide de ce qui a changé
git add -A
git commit -m "feat(scheduling): contrôle de disponibilité (EF-27)"
git push -u origin feat/EF-27-controle-disponibilite
```

Puis sur GitHub : **Compare & pull request** → remplir le modèle → les relecteurs (CODEOWNERS) sont ajoutés automatiquement → attendre la CI verte et une approbation → **Squash and merge** → la branche est supprimée automatiquement.

Pendant la relecture, corrigez en ajoutant des commits sur la même branche (`git push`), sans réécrire l’historique.

## 3. Conventions

| Élément     | Règle                                                                                             | Exemple                                                                          |
| ----------- | ------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------- |
| Branche     | `<type>/<exigence>-<sujet-court>`                                                                 | `feat/EF-27-controle-disponibilite`, `fix/RG-22-numerotation`, `ci/publish-ghcr` |
| Commit      | [Conventional Commits](https://www.conventionalcommits.org/fr/), vérifié par le hook `commit-msg` | `fix(billing): numérotation annuelle des factures (RG-22)`                       |
| Types       | `feat` `fix` `docs` `test` `refactor` `perf` `style` `build` `ci` `chore` `revert`                |                                                                                  |
| Titre de PR | Même format qu’un commit : il devient le message du commit fusionné (squash)                      | `feat(agenda): vue semaine (EF-30)`                                              |
| Taille      | Une PR = une tâche ; au-delà de ~400 lignes modifiées (hors fichiers générés), découper           |                                                                                  |

## 4. Qui relit quoi

Le fichier [`.github/CODEOWNERS`](.github/CODEOWNERS) désigne automatiquement les relecteurs selon les dossiers modifiés : backend, frontend, IA, QA, DevOps (Dockerfiles, `infra/`, `.github/`, `compose.yaml`, `Makefile`).

## 5. Signaler un problème

Onglet **Issues** → _Anomalie_ (avec la gravité du §13.2) ou _Tâche / fonctionnalité_. Citez l’issue dans la PR (`Closes #12`) pour qu’elle se ferme à la fusion.

## 6. Ce qui ne doit jamais être commité

`.env`, mots de passe, clés, certificats, sauvegardes (`backups/`), données patient réelles, enregistrements de dictée. `.gitignore` et gitleaks bloquent la plupart des cas ; en cas de doute, demandez à l’équipe DevOps **avant** de pousser (un secret poussé doit être considéré comme compromis et changé).
