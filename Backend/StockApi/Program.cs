using System.Data;
using System.Text.Json.Serialization;
using Microsoft.Data.SqlClient;
using StockApi.Repositories;
using StockApi.Data;
using StockApi.Dtos;
//using StockApi.Repositories;

var builder = WebApplication.CreateBuilder(args);

builder.Services.AddControllers();
builder.Services.AddEndpointsApiExplorer();
builder.Services.AddSwaggerGen();

builder.Services.AddCors(o => o.AddDefaultPolicy(p =>
    p.AllowAnyOrigin().AllowAnyHeader().AllowAnyMethod()));

builder.Services.ConfigureHttpJsonOptions(o =>
{
    o.SerializerOptions.DefaultIgnoreCondition = JsonIgnoreCondition.WhenWritingNull;
});

// ✅ ConnectionString'i kesin al + boşsa patlat (erken teşhis)
builder.Services.AddScoped<IDbConnection>(_ =>
{
    var cs = builder.Configuration.GetConnectionString("Sql");
    if (string.IsNullOrWhiteSpace(cs))
        throw new InvalidOperationException("ConnectionStrings:Sql boş veya bulunamadı. appsettings*.json kontrol et.");
    return new SqlConnection(cs);
});

// ✅ DI
builder.Services.AddSingleton<Db>();
builder.Services.AddScoped<SalesRepository>();
builder.Services.AddScoped<CustomerRepository>();
builder.Services.AddScoped<SupplierRepository>();
builder.Services.AddScoped<CategoryRepository>();
builder.Services.AddScoped<ProductRepository>();
builder.Services.AddScoped<StockRepository>();
builder.Services.AddScoped<PaymentsRepository>();
builder.Services.AddScoped<IWarningRepository, WarningRepository>();
builder.Services.AddScoped<IReportRepository, ReportRepository>();

var app = builder.Build();

app.UseCors();
app.UseSwagger();
app.UseSwaggerUI();

app.MapGet("/", () => "API OK");

// BURAYA EKLE
app.MapGet("/api/warnings/payments/count", async (IWarningRepository repo) =>
{
    var count = await repo.GetPaymentWarningCountAsync();

    return Results.Ok(new
    {
        title = "Ödemeler",
        count = count
    });
})
.WithTags("Warnings");

app.MapGet("/api/warnings/payments", async (IWarningRepository repo) =>
{
    var warnings = await repo.GetPaymentWarningsAsync();
    return Results.Ok(warnings);
})
.WithTags("Warnings");

app.MapGet("/api/warnings/stocks/count", async (IWarningRepository repo) =>
{
    var count = await repo.GetZeroStockWarningCountAsync();

    return Results.Ok(new
    {
        title = "Stok",
        count = count
    });
})
.WithTags("Warnings");

app.MapGet("/api/warnings/stocks", async (IWarningRepository repo) =>
{
    var warnings = await repo.GetZeroStockWarningsAsync();
    return Results.Ok(warnings);
})
.WithTags("Warnings");

app.MapGet("/api/warnings/warehouses/count", async (IWarningRepository repo) =>
{
    var count = await repo.GetWarehouseWarningCountAsync();

    return Results.Ok(new
    {
        title = "Depo",
        count = count
    });
})
.WithTags("Warnings");

app.MapGet("/api/warnings/warehouses", async (IWarningRepository repo) =>
{
    var warnings = await repo.GetWarehouseWarningsAsync();
    return Results.Ok(warnings);
})
.WithTags("Warnings");





app.MapControllers();

app.Run();
