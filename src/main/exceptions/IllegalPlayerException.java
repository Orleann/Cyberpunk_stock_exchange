package main.exceptions;

public class IllegalPlayerException extends Exception{
    public IllegalPlayerException(String message) {
        super(message);
    }
    public IllegalPlayerException(String message, Throwable cause) {super(message,cause);}
}
