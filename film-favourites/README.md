# Film favourites

**Question:** can a model help a film buyer spot audience favourites better than following the critics?

**Answer:** yes, modestly. On 1,389 films the model had never seen, it found the same number of favourites as a critic score rule (458 against 457) with 45 fewer bids.

![Models compared with the critic score rule on test films](images/test_comparison.png)

## How it works

Three models (logistic regression, random forest, neural network) were compared with a simple rule: buy when the critic score is high enough. The features include genre, budget, cast and director track record, and what critics write.

All three models scored about the same, so the simplest one was chosen: logistic regression. It is easier to explain and to retrain.

| | Critic score rule | Chosen model |
|---|---|---|
| Bids | 762 | 717 |
| Bids that became favourites | 60% | 64% |
| AUC | 0.744 | 0.799 |
| F1 | 0.677 | 0.702 |

## Where to look

| Notebook | What it shows |
|---|---|
| [02_evaluation_and_explainability.ipynb](02_evaluation_and_explainability.ipynb) | Test results, uncertainty, and why the model rates a film high or low |
| [01_neural_network.ipynb](01_neural_network.ipynb) | Grid search over 96 networks, overfitting, and what review text adds |

The notebooks are saved with their results and are meant to be read, not run.

## Known limits

- The gain in F1 is small: +0.025, with a 95% interval from +0.002 to +0.050.
- Part of the reviews appear after release, so results at release would be somewhat lower.
- The model is good at finding hidden gems, but rarely rejects critic favourites that audiences dislike.

Built by a team of four. Tools: Python, scikit-learn, Keras, SHAP.
