# Function to test for unusually long runs or unusually few crossings ----------
runs_analysis <- function(y, cl) {
  runs        <- sign(y - cl)
  runs        <- runs[runs != 0 & !is.na(runs)]
  run.lengths <- rle(runs)$lengths
  n.useful    <- sum(run.lengths)
  longest.run <- max(run.lengths)
  n.crossings <- length(run.lengths) - 1
  lr.max      <- round(log2(n.useful) + 3)
  nc.min      <- qbinom(0.05, n.useful - 1, 0.5)

  longest.run > lr.max || n.crossings < nc.min
}

# Function to calculate centre line and control limits -------------------------
get_limits <- function(y, n, chart) {
  cl <- sum(y, na.rm = TRUE) / sum(n, na.rm = TRUE)
  y <- y / n

  if (chart == 'i') {
    s <- mean(abs(diff(y)), na.rm = TRUE) / 1.128
  } else if (chart == 'c') {
    s <- sqrt(cl)
  } else if (chart == 'u') {
    s <- sqrt(cl / n)
  } else if (chart == 'p') {
    s <- sqrt(cl * (1 - cl) / n)
  } else {
    cl <- median(y, na.rm = TRUE)
    s <- NA
  }

  lcl <- cl - 3 * s
  ucl <- cl + 3 * s

  if (chart %in% c('c', 'u', 'p')) {
    lcl <- pmax(0, lcl)
  }

  if (chart == 'p') {
    ucl <- pmin(1, ucl)
  }

  data.frame(y, cl, lcl, ucl)
}

# Function to plot run and control charts --------------------------------------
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

  xna    <- !complete.cases(y, n)
  y[xna] <- NA
  x[xna] <- NA

  limits <- get_limits(y, n, chart)
  y      <- limits$y * multiply
  cl     <- limits$cl * multiply
  lcl    <- limits$lcl * multiply
  ucl    <- limits$ucl * multiply

  runs.signal                       <- runs_analysis(y, cl)
  sigma.signal                      <- y < lcl | y > ucl
  sigma.signal[is.na(sigma.signal)] <- FALSE

  plot(x, y,
       type = 'n',
       ylim = range(y, cl, lcl, ucl, na.rm = TRUE),
       las  = 1,
       ...)
  lines(x, cl, col = runs.signal + 1, lty = runs.signal + 1)
  lines(x, lcl)
  lines(x, ucl)
  lines(x, y)
  points(x, y, pch = 19, col = sigma.signal + 1)
}

# Test cases using synthetic data ----------------------------------------------
l <- 24
x <- seq(as.Date('2025-01-01'),
         by         = 'month',
         length.out = l)

y <- rnorm(l)
spc(y)
spc(x, y)
spc(x, y, chart = 'i')

n <- round(runif(l, 30, 40))
y <- rbinom(l, n, 0.8)
spc(x, y, n, chart = 'p')

u <- runif(l, 900, 1100)
y <- rpois(l, 25)
spc(x, y, chart = 'c')
spc(x, y, u, chart = 'u', multiply = 1000)

y[8] <- NA
spc(x, y, u, chart = 'u', multiply = 1000)

# Tests using bacteremia dataset -----------------------------------------------
d <- read.csv('data/bacteremia.csv',
              comment.char = '#',
              colClasses = c(month = 'Date'))

spc(month, risk_days, data = d, chart = 'i')
spc(month, ha_infections, data = d, chart = 'c')
spc(month, ha_infections, risk_days, data = d, chart = 'u', multiply = 10000)
spc(month, deaths, patients, data = d, chart = 'p', multiply = 100)
