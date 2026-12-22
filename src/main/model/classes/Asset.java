package main.model.classes;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.*;

public abstract class Asset {
    private final String ticker; //Kod danej rzeczy, typu "ARSK", "E$", lub "COPP" itd.
    private final String name; //Nazwa aktywa.
    private final String type; //"CORPORATION" lub "CURRENCY" lub "RESOURCE".
    private BigDecimal currentPrice; //Obecna cena.
    private final List<BigDecimal> priceHistory; //Historia cen aktywa.
    private final double baseChange; //Bazowa zmienność ceny aktywa (0.05 = zmienność 5%).

    protected Asset(String ticker, String name, String type, BigDecimal initialPrice, List<BigDecimal> priceHistory, double baseChange) throws IllegalAccessException {
        if(ticker == null || ticker.isBlank()){
            throw new IllegalAccessException("Ticker nie może być pusty.");
        }
        if(initialPrice == null || initialPrice.compareTo(BigDecimal.ZERO) <= 0){
            throw new IllegalAccessException("Cena początkowa musi być większa od 0.");
        }
        if(baseChange < 0){
            throw new IllegalAccessException("Zmienność podstawowa nie może być mniejsza od 0.");
        }

        this.ticker = ticker.toUpperCase();
        this.name = Objects.requireNonNull(name, "Nazwa nie może być pusta");
        this.type = Objects.requireNonNull(type, "Aktywo musi mieć określony typ.");
        this.currentPrice = initialPrice.setScale(2, RoundingMode.HALF_UP);
        this.baseChange = baseChange;
        this.priceHistory = new ArrayList<>();
        this.priceHistory.add(currentPrice);
    }

    public abstract BigDecimal getTransactionFee(); //Inna opłata za tranzakację, zależnie od typu aktywa.

    public synchronized void applyNewPrice(BigDecimal newPrice){
        if(newPrice == null || newPrice.compareTo(BigDecimal.ZERO) <= 0){
            newPrice = new BigDecimal("0.01");
        }
        this.currentPrice = newPrice.setScale(2, RoundingMode.HALF_UP);
        this.priceHistory.add(this.currentPrice);
    } //Ustawienie nowej ceny dla aktywa.

    public synchronized double getLastChangePercent(){
        if(priceHistory.size() < 2){
            return 0.0;
        }
        BigDecimal previous = priceHistory.get(priceHistory.size() - 2);
        return currentPrice.subtract(previous).divide(previous, 4, RoundingMode.HALF_UP).doubleValue() * 100.0;
    } //Wyliczenie zmiany ceny względem poprzedniej.

    public String getTicker(){
        return ticker;
    }
    public String getName(){
        return name;
    }
    public String getType(){
        return type;
    }
    public BigDecimal getCurrentPrice(){
        return currentPrice;
    }
    public synchronized List<BigDecimal> getPriceHistory(){
        return Collections.unmodifiableList(new ArrayList<>(priceHistory));
    }
    public double getBaseChange(){
        return baseChange;
    }

    @Override
    public boolean equals(Object o){
        if(this == o) return true;
        if(!(o instanceof Asset asset)) return false;
        return ticker.equals(asset.ticker);
    }

    @Override
    public int hashCode(){
        return Objects.hash(ticker);
    }

    @Override
    public String toString(){
        return String.format("%s (%s) - %.2f E$", name, ticker, currentPrice);
    }
}
