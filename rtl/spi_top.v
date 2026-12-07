
module spi_top (


  input wire    pclk,
  input wire    preset_n,
  input wire [2:0] paddr,
  input wire    pwrite,
  input wire    psel,
  input wire    penable,
  input wire [7:0] pwdata,

  // SPI Ports
  input wire    miso,
  output wire [7:0] prdata,
  output wire    pready,
  output wire    pslverr,
  output wire    spi_interrupt_request,
  output wire    mosi,
  output wire    sclk,
  output wire    ss
);

  wire [1:0] spi_mode_w;
  wire spiswai_w; //stop and wait mode wire

  wire [2:0] sppr_w, spr_w; //baudrate divisor wires
  wire [11:0]baudratedivisor_w; //baudrate divisior wire

  wire [15:0]baudratedivisor_sw = {4'd0,baudratedivisor_w};

  wire cpol_w,cpha_w; //sclk cpol and cpha wires

  wire [7:0] mosi_data_w, miso_data_w; //miso and mosi data wires

  wire mstr_w; //master wire
  wire lsbfe_w; //LSB first wire

  wire send_data_w, receive_data_w, tip_w; //send data,receive data, tip wires
  wire ss_internal_w; //slave select wire
  wire mosi_sclk_rise_w, mosi_sclk_fall_w; //mosi wires
  wire miso_sclk_rise_w, miso_sclk_fall_w; //miso wires

  // Direct assignment to physical SS pin
  assign ss = ss_internal_w;

  // 1. Baud Rate Generator
  Baud_rate_generator U_BAUD_GEN (
    .pclk(pclk),
    .preset_n(preset_n),
    .spi_mode_i(spi_mode_w),
     .spiswai_i(spiswai_w),
     .sppr_i(sppr_w),
    .spr_i(spr_w),
    .cpol_i(cpol_w),
    .cpha_i(cpha_w),
    .ss_i(ss_internal_w),

    .sclk_o(sclk),
    .mosi_send_sclk_o(mosi_sclk_rise_w),
    .mosi_send_sclk0_o(mosi_sclk_fall_w),
    .miso_receive_sclk_o(miso_sclk_rise_w),
    .miso_receive_sclk0_o(miso_sclk_fall_w),
     .BaudRateDivisor_o(baudratedivisor_w)
  );

  // 2. Shift Register
  shift_register U_SHIFT_REG (
    .pclk(pclk),
    .preset_n(preset_n),
    .ss_i(ss_internal_w), //slave select
     .send_data_i(send_data_w), //send data input
     .receive_data_i(receive_data_w), //receive data from the slave select
      .lsbfe_i(lsbfe_w), //lsbfe from SPICR1
      .cpol_i(cpol_w), //cpol from SPICR1
      .cpha_i(cpha_w), //cpha from SPICR1
      .miso_receive_sclk_i(miso_sclk_rise_w), //miso receive rising
      .miso_receive_sclk0_i(miso_sclk_fall_w), //miso receive falling
      .mosi_send_sclk_i(mosi_sclk_rise_w), //mosi send rising
      .mosi_send_sclk0_i(mosi_sclk_fall_w), //mosi send falling
      .miso_i(miso), //miso
      .data_mosi_i(mosi_data_w),

      .mosi_o(mosi),
      .data_miso_o(miso_data_w)
  );

  // 3. APB Slave Interface
  apb_slave_interface U_APB_INTF (
    .pclk(pclk),
    .preset_n(preset_n),
    .paddr_i(paddr),
    .pwrite_i(pwrite),
    .psel_i(psel),
    .penable_i(penable),
    .pwdata_i(pwdata),
    .ss_i(ss_internal_w),
    .miso_data_i(miso_data_w),
    .receive_data_i(receive_data_w),
    .tip_i(tip_w),

    // Outputs to CPU
    .prdata_o(prdata),
    .pready_o(pready),
    .pslverr_o(pslverr),
    .spi_interrupt_request_o(spi_interrupt_request),

    // Control outputs to Hardware
    .mstr_o(mstr_w),
    .cpol_o(cpol_w),
    .cpha_o(cpha_w),
    .lsbfe_o(lsbfe_w),
    .spiswai_o(spiswai_w),
    .sppr_o(sppr_w),
    .spr_o(spr_w),
    .spi_mode_o(spi_mode_w),
    .send_data_o(send_data_w),
    .mosi_data_o(mosi_data_w)
  );

  // 4. Slave Control Select
  slave_control_select U_SLAVE_CTRL (
        .pclk(pclk),
        .preset_n(preset_n),
        .mstr_i(mstr_w),
        .spiswai_i(spiswai_w),
        .spi_mode_i(spi_mode_w),
        .send_data_i(send_data_w),
        .BaudRateDivisor_i(baudratedivisor_sw),


        .receive_data_o(receive_data_w),
        .ss_o(ss_internal_w),
        .tip_o(tip_w)
  );

endmodule
