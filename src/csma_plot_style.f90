! Shared pieces of the csm-analysis figures: the colour cycle, opening and closing a figure,
! and the scaling of plotted values (sign flip for compression_positive, strains in %).
!
! Drawing goes through fplotlib, which works on one current figure, like matplotlib's pylab: open_figure
! or open_panels starts a new one, the panels are drawn, and save_figure writes it.

module mod_csma_plot_style
   use mod_csma_kinds, only: wp
   use fplotlib,     only: figure, clf, savefig, suptitle, figlegend, constrained_layout, subplots_adjust, &
                           set_xlabel => xlabel, set_ylabel => ylabel, status_t
   use stdlib_error, only: state_type, STDLIB_IO_ERROR, STDLIB_SUCCESS
   implicit none
   private
   public :: series_colour, plot_scales, check_history, label_panel, open_figure, open_panels, add_heading, save_figure

   real(wp), parameter :: DPI = 100.0_wp   !! pixels per inch: figure sizes are given in pixels

   ! The matplotlib tab10 cycle
   character(len=7), parameter :: COLOURS(10) = ["#1f77b4", "#ff7f0e", "#2ca02c", "#d62728", "#9467bd", &
                                                 "#8c564b", "#e377c2", "#7f7f7f", "#bcbd22", "#17becf"]

contains

   pure function series_colour(i) result(colour)
      !! Colour of series i (1-based) as "#rrggbb"; the cycle repeats after 10.
      integer, intent(in) :: i
      character(len=7) :: colour

      colour = COLOURS(modulo(i - 1, size(COLOURS)) + 1)
   end function series_colour

   subroutine open_figure(width, height)
      !! Starts a new figure with a single panel, sized to fit its labels.
      integer, intent(in) :: width, height   !! [pixels]

      call figure(figsize=[width, height]/DPI, dpi=DPI)
      call constrained_layout()
   end subroutine open_figure

   subroutine open_panels(width, height, n_rows, n_cols)
      !! Starts a new figure of several panels, with room for a title above them and a legend below. The
      !! margins are set here because fplotlib's constrained_layout leaves no room for a shared legend.
      integer, intent(in) :: width, height   !! [pixels]
      integer, intent(in) :: n_rows, n_cols

      ! Space for tick and axis labels, title and legend [pixels]
      real(wp), parameter :: LEFT = 75.0_wp, RIGHT = 20.0_wp, TOP = 45.0_wp, BOTTOM = 105.0_wp
      real(wp), parameter :: GAP_X = 85.0_wp, GAP_Y = 65.0_wp
      real(wp) :: panel_width, panel_height

      panel_width  = (width  - LEFT - RIGHT - (n_cols - 1)*GAP_X)/n_cols
      panel_height = (height - TOP - BOTTOM - (n_rows - 1)*GAP_Y)/n_rows

      call figure(figsize=[width, height]/DPI, dpi=DPI)
      call subplots_adjust(left=LEFT/width, right=1.0_wp - RIGHT/width, bottom=BOTTOM/height, &
                           top=1.0_wp - TOP/height, wspace=GAP_X/panel_width, hspace=GAP_Y/panel_height)
   end subroutine open_panels

   subroutine add_heading(title, n_labels)
      !! Title and legend of a figure with several panels. The legend is shared, below the panels: label
      !! the curves of one panel only.
      character(len=:), allocatable, intent(in) :: title      !! none if unallocated
      integer,                       intent(in) :: n_labels   !! labelled curves; 0: no legend

      if (allocated(title)) call suptitle(title)
      if (n_labels > 0) call figlegend(loc="lower center", ncol=min(n_labels, 6))
   end subroutine add_heading

   subroutine save_figure(filename, where_at, status)
      !! Writes the current figure (format from the file extension) and clears it.
      character(len=*), intent(in)  :: filename, where_at
      type(state_type), intent(out) :: status
      type(status_t) :: written

      call savefig(filename, status=written)
      call clf()
      if (written%ok()) then
         status = state_type(STDLIB_SUCCESS)
      else
         status = state_type(where_at, STDLIB_IO_ERROR, trim(written%message))
      end if
   end subroutine save_figure

   pure subroutine plot_scales(compression_positive, strain_in_percent, sign, strain_scale, strain_unit)
      !! Factors applied to plotted values: sign = -1 flips signed quantities to compression
      !! positive (F3); strain_scale = 100 plots strains in %.
      logical,  intent(in)  :: compression_positive, strain_in_percent
      real(wp), intent(out) :: sign, strain_scale
      character(len=:), allocatable, intent(out) :: strain_unit

      sign = 1.0_wp
      if (compression_positive) sign = -1.0_wp
      strain_scale = 1.0_wp
      strain_unit  = "[-]"
      if (strain_in_percent) then
         strain_scale = 100.0_wp
         strain_unit  = "[%]"
      end if
   end subroutine plot_scales

   pure subroutine check_history(sig, eps, i, error)
      !! Shape check for test i: sig and eps are (6, n) with the same n. error is left
      !! unallocated when they are fine.
      real(wp), intent(in) :: sig(:,:), eps(:,:)
      integer,  intent(in) :: i
      character(len=:), allocatable, intent(out) :: error
      character(len=16) :: number

      write(number, '(i0)') i
      if (size(sig, 1) /= 6 .or. size(eps, 1) /= 6) then
         error = "test "//trim(number)//": sig and eps must have 6 rows"
      else if (size(sig, 2) /= size(eps, 2)) then
         error = "test "//trim(number)//": sig and eps have different numbers of states"
      end if
   end subroutine check_history

   subroutine label_panel(xlabel, ylabel)
      !! Axis labels of the current panel.
      character(len=*), intent(in) :: xlabel, ylabel

      call set_xlabel(xlabel)
      call set_ylabel(ylabel)
   end subroutine label_panel

end module mod_csma_plot_style
