#import "template.typ": *
#import "tags.typ": *

#proposed Discussed 2026-09-30, after milestone 2. Nothing in this chapter is agreed yet; it records
the options so that the decisions (Q4, Q5, Q6, Q9--Q12) can be made later with the context at hand.

The deferred pieces of @ch-arch (file readers F9/F11, `mod_csma_compare`, calibration @sec-calib)
depend on each other in a fixed order: *data, then readers, then comparison, then optimization*.
The data set chosen first shapes the file format, the metadata, and which residuals matter, so it
comes first.

= Geotechnical data to compare against <sec-data>

#open-tag Q5. Candidates named in the discussion. The links and current availability have *not*
been checked yet.

#table(
  columns: (auto, 1fr),
  table.header([*Source*], [*Why it is a candidate*]),
  [Karlsruhe fine sand (Wichtmann and Triantafyllidis)], [Leading candidate. Open, one sand, many
    drained and undrained monotonic triaxial tests, oedometric and cyclic tests, published for model
    calibration (hypoplasticity, SANISAND, ...). Plain text or Excel.],
  [DesignSafe-CI Data Depot (NHERI), LEAP projects], [Ottawa F-65 sand: cyclic triaxial, DSS, and
    monotonic tests from several labs. Well documented, but each lab has its own format.],
  [Verdugo and Ishihara (1996), Toyoura sand], [The classic critical-state check: drained and
    undrained tests over a range of densities. Usually digitized from the paper, so lower quality, but
    almost every model paper compares with it.],
  [Zenodo, Mendeley Data], [More and more calibration papers deposit their raw lab data here. Search
    "triaxial" with the name of the sand.],
  [AGS4 (UK), DIGGS (US, XML)], [Exchange formats for site-investigation data. Not worth supporting
    now; useful as references when designing our own metadata (@sec-files).],
)

== Matching data to the first models (2026-10-02) <sec-data-models>

#proposed The short-term models are Mohr--Coulomb with softening, Modified Cam Clay, and NorSand
(Q10). They need two materials: a sand over a range of densities (NorSand, Mohr--Coulomb softening)
and a reconstituted clay at several OCRs (Cam Clay). Suggestion: the two *Karlsruhe databases of
Wichtmann and Triantafyllidis*, the sand (2016) and the kaolin (2018), from the same lab with the same file layout.

Checked 2026-10-02 by downloading `TMD1-5.zip` and `M02+M10-M12.zip`:

- *Access.* Each test series downloads as a zip, without login, from `torsten-wichtmann.de`
  (`KFSDB.htm`, `database-kaolin.htm`). The full packages on `soilmodels.com` need an account. The
  two papers are linked as PDFs from the same pages. A license is not stated on those pages (not
  checked further).
- *Format.* One `.dat` file per test: whitespace or tab separated, CRLF line ends, one line of
  column names, one line of units, one blank line, then numbers. Compression positive, strains in %,
  stresses in kPa. Readable with `loadtxt` after skipping three rows (CRLF handling not checked).
  The column sets differ between test types: drained sand gives $epsilon_1$, $epsilon_v$, $epsilon_3$,
  $epsilon_q$, $e$ (labelled `[%]`, but it is the void ratio), $q$, $p'$, $eta$. Undrained kaolin gives $epsilon_1$, $u$,
  $sigma_3$, $sigma'_3$, $sigma_1$, $sigma'_1$, $p'$, $q$. So the sidecar column map (Q9) is needed.

#table(
  columns: (auto, auto, 1fr),
  table.header([*Model*], [*Series*], [*Why*]),
  [NorSand], [sand TMD1--25, TMU, OE, ISO], [Drained triaxial in five density groups,
    $I_(D 0) = 0.15$--$0.95$, so a range of state parameters; undrained tests on loose samples for
    static liquefaction; void ratio given in each line, for $psi$.],
  [Mohr--Coulomb + softening], [sand TMD (dense groups)], [Dense samples peak and then
    soften to critical state; loose ones do not, which tests the softening law.],
  [Modified Cam Clay], [kaolin M1--M15], [Undrained monotonic: $p_0$ varied (M1--M5), OCR varied
    (M2, M10--M12), rate (M6--M9). No drained monotonic clay tests in the listing, so Cam Clay is
    calibrated on undrained paths; the oedometric kaolin tests in the paper are not in the per-test
    listing (not checked whether they are in the full package).],
)

Consequences: Cam Clay on kaolin needs undrained driving in `element-driver` and $u$ in
`mod_csma_lab`, so Q11 would become "yes" once the clay model is calibrated. Starting with the
sand drained tests (NorSand or Mohr--Coulomb) postpones that. Rejected for now: LEAP Ottawa F-65
(a format for each lab), Verdugo and Ishihara (digitized). Jefferies and Been's NorSand data sets
(Erksak, Ticino) would be a NorSand check, but no download was found (not checked further).

= From lab data to `sig(6, n)` and `eps(6, n)` <sec-lab>

Lab files are not in `csm-analysis`'s form (F2, F3, F5). A triaxial test gives $sigma_a$, $sigma_r$ (or $q$,
$p'$), $epsilon_a$, $epsilon_v$, often pore pressure $u$; compression positive; strains often in %
and stresses in kPa. `mod_csma_lab` would

- convert units and flip signs to tension positive (F3);
- fill the Voigt arrays under axisymmetry, axis 1 vertical: $sigma_(22) = sigma_(33) = sigma_r$,
  $epsilon_(22) = epsilon_(33) = (epsilon_v - epsilon_a)\/2$, shear terms zero;
- keep the extras: initial void ratio $e_0$, consolidation stress, drainage condition, $u$.

`element-driver` needs those extras to *replay* the test (initial state and loading path), which is
where `record_t` (F11) comes back: it is to be shaped by the lab files, as F11 says, not by
`history_t`.

= File formats and readers <sec-files>

#open-tag Q4, Q9. Suggested layout: *a CSV with the numbers plus a small sidecar file with the
metadata* (test type, units, sign convention, which column holds which quantity, initial state).

#table(
  columns: (auto, auto, 1fr),
  table.header([*Need*], [*Library*], [*Notes*]),
  [numeric CSV or whitespace], [`stdlib_io` `loadtxt`, `savetxt`], [Already a dependency. In
    `../../stdlib` (`9e4c2302`, 2025-10-17) `loadtxt` takes `skiprows`, `max_rows`, and a
    one-character `delimiter` (checked). Numbers only: no column names.],
  [CSV with headers or mixed types], [`jacobwilliams/csv-fortran`], [Columns mapped by header name.],
  [JSON], [`jacobwilliams/json-fortran`], [Mature, builds with fpm.],
  [TOML], [`toml-f`], [What fpm itself uses; good for calibration run files.],
  [`.npy`], [`stdlib_io_npy`], [Already available; easy exchange with Python.],
  [HDF5, netCDF], [--], [Too heavy for element tests; not now.],
)

= Libraries for analysis <sec-libs>

- *stdlib* (already a dependency): `stdlib_stats` (mean, variance, correlation, moments),
  `stdlib_linalg` (least squares, SVD; for sensitivity and covariance at the optimum), sorting,
  strings.
- *Interpolation* for `mod_csma_compare`: `jacobwilliams/finterp` (linear) or
  `jacobwilliams/bspline-fortran`.
- *Optimizers*:
  - `fortran-lang/minpack`: Levenberg--Marquardt, already planned (@sec-calib);
  - *PRIMA* (Zaikun Zhang): modern Fortran BOBYQA, NEWUOA, COBYLA; derivative free, with bounds.
    Strongly worth considering (see @sec-opt);
  - global search: `jacobwilliams/pikaia` (genetic algorithm) or a small differential evolution
    written here.

= What kind of optimization <sec-opt>

#open-tag Q6, Q12. Calibration is *bounded, weighted, nonlinear least-squares parameter
identification over several tests*. Features of constitutive models that steer the method:

- *Noisy, non-smooth objective.* Yield-surface switches and substepping tolerances make
  finite-difference gradients unreliable. This favours a derivative-free local method (BOBYQA) over
  plain LM, or LM with carefully chosen steps.
- *Several minima, correlated parameters* (e.g. $lambda$ and $N$ trade off). Usual recipe: global
  search (differential evolution or CMA-ES), then local polish, then the Jacobian at the optimum to
  report sensitivity and identifiability.
- *Residual design, the hard part, in `mod_csma_compare`.*
  - Abscissa: $epsilon_a$ for monotonic tests; arc length or step index for cyclic or non-monotonic
    paths.
  - Normalization per quantity: $q$ in kPa and $epsilon_v$ dimensionless must be made comparable.
  - Weights per test.
- *Parameter scaling.* Optimize in normalized or log space; parameters span orders of magnitude.
- *Later:* multi-objective (Pareto front between, say, triaxial and oedometer fits), Bayesian or
  MCMC for uncertainty. Element tests are cheap, so these are feasible.

Element tests run fast and `element-driver` has no global state (D11), so a population of parameter
sets can run in parallel (OpenMP), which is an advantage of doing this in Fortran.

= Proposed order <sec-order>

+ Choose one reference data set (Karlsruhe fine sand suggested) and one model to calibrate (Q5,
  Q10).
+ `mod_csma_lab`, `mod_csma_csv`: CSV plus sidecar into Voigt arrays and initial state; revisit
  `record_t` (F11, Q4, Q9).
+ `mod_csma_compare`: interpolation, residuals, normalization; check by plotting model against data
  with the existing figures (milestone 3).
+ `simulator_t`, then LM (minpack) and BOBYQA (PRIMA) on one test, then several tests, then a
  global search (Q6, Q12).
