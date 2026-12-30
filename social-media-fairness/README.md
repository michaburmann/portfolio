# Social media and fairness

**Question:** do people who use social media more often also find it fairer?

**Answer:** a little. Frequent users give a median fairness score of 3.0 out of 5, against 2.5 for people who use it sometimes or less. The link is weak (Spearman's rho 0.14, p < 0.001, 633 people in four countries).

![Correlation between frequency of use and each score in the survey](images/frequency_and_scores.png)

*Higher means a stronger link with frequent use. UCD, UAE, REVP and BC describe the feed, NCR to ON are values, and PF is perceived fairness.*

## How it works

The project builds on a published survey study by Dey, Alashhy, Bhaumik and Weltevreden (FAccT 2026). The survey asked how often people use social media, but the paper does not use that answer. I added it to their model.

| Part | Method | What it shows |
|---|---|---|
| A | Spearman correlation, Kruskal-Wallis | Frequent users report more repetition, more trends and more confirmation of their own views |
| B | Structural equation model | Part of the link with fairness runs through how people experience their feed |
| C | PCA and K-means | Two profiles that overlap strongly |

## Where to look

[social_media_use_and_fairness.ipynb](social_media_use_and_fairness.ipynb) holds my own analysis with its results. It is meant to be read, not run.

## Known limits

- Everyone answered at one moment, so this can't show what causes what.
- The extended model fits better than the one without direct paths from frequency (CFI 0.87 against 0.53), but still not well.
- The two profiles in part C are weakly separated (silhouette 0.08).
- 87% of the respondents use social media often or always, so light users are few.

## Source and credits

The survey data belongs to the study below and came with the course assignment. It is not included.

Dey, D., Alashhy, M. Z., Bhaumik, D., & Weltevreden, J. W. J. (2026). A methodology to assess polarization on social media. *FAccT '26*, 60-80. https://doi.org/10.1145/3805689.3812263

Team project of four people, in which the data was cleaned together. This folder holds only my own sub-question. Tools: Python, pandas, SciPy, semopy, scikit-learn.
