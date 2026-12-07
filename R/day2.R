# Function test for unusually long runs or unusually few crossings -------------
runs_analysis <- function(y, cl) {
  runs <- sign(y - cl)
  runs <- runs[runs != 0 & !is.na(runs)]
  run.lengths <- rle(runs)$lengths
  longest.run <- max(run.lengths)
  n.crossings <- length(run.lengths) - 1
  n.useful <- sum(run.lengths)
  lr.max <- round(log2(n.useful) + 3)
  nc.min <- qbinom(0.05, n.useful - 1, 0.5)
  longest.run > lr.max || n.crossings < nc.min
}

# Function to calculate centre line and control limits -------------------------
get_limits <- function(y, n, chart) {
  cl <- sum(y) / sum(n)
  y <- y / n

  if (chart == 'i') {
    s <- mean(abs(diff(y))) / 1.128
  } else if (chart == 'c') {
    s <- sqrt(cl)
  } else if (chart == 'u') {
    s <- sqrt(y / n)
  } else if (chart == 'p') {
    s <- sqrt(cl * (1 - cl) / n)
  } else {
    cl <- median(y)
    s <- NA
  }

  lcl <- cl - 3 * s
  ucl <- cl + 3 * s

  # reset LCL < 0 to 0
  if (chart %in% c('c', 'u', 'p')) {
    lcl <- pmax(0, lcl)
  }

  # reset UCL > 1 to 1
  if (chart == 'p') {
    ucl <- pmin(1, ucl)
  }

  data.frame(y, cl, lcl, ucl)
}

# Function to plot SPC chart ---------------------------------------------------
spc <- function(x, y = NULL, n = 1,
                data = NULL,
                chart = c('run', 'i', 'c', 'u', 'p'),
                multiply = 1,
                ...) {
  x <- eval(substitute(x), data, parent.frame())
  y <- eval(substitute(y), data, parent.frame())
  n <- eval(substitute(n), data, parent.frame())

  if (is.null(y)) {
    y <- x
    x <- seq_along(y)
  }

  if (length(n) == 1) {
    n <- rep(n, length(y))
  }

  chart <- match.arg(chart)

  limits <- get_limits(y, n, chart)

  y <- limits$y * multiply
  cl <- limits$cl * multiply
  lcl <- limits$lcl * multiply
  ucl <- limits$ucl * multiply

  runs.signal <- runs_analysis(y, cl)
  sigma.signal <- y < lcl | y > ucl
  sigma.signal[is.na(sigma.signal)] <- FALSE

  plot(x, y,
       type = 'n',
       ylim = range(y, lcl, ucl, na.rm = TRUE),
       las = 1,
       ...)
  lines(x, lcl)
  lines(x, ucl)
  lines(x, cl, col = runs.signal + 1, lty = runs.signal + 1)
  lines(x, y)
  points(x, y, pch = 19, col = sigma.signal + 1)
}

# Test cases -------------------------------------------------------------------

l <- 24
x <- seq(as.Date('2025-01-01'), by = 'month', length.out = l)

# I chart
y <- rnorm(l)
spc(y)
spc(x, y)
spc(x, y, chart = 'i')
spc(x, y, chart = 'i')

# C and U charts for event counts and rates
e <- rpois(l, 25)
u <- runif(l, 90, 110)
spc(x, e, chart = 'c')
spc(x, e, u, chart = 'u', multiply = 100)

# P chart for proportions
o <- round(u)
n <- rbinom(l, o, 0.8)
spc(x, n, o,
    chart = 'p',
    multiply = 100,
    main = 'P chart',
    ylab = '%',
    xlab = 'Month')

# Data from data frame
d <- read.csv('data/bacteremia.csv',
              comment.char = '#',
              colClasses = c(month = 'Date'))

spc(d$risk_days, chart = 'i')
spc(d$month, d$deaths, d$patients)
spc(month, deaths, patients, data = d, chart = 'p')
