package main.exceptions;

public class IllegalValueException extends Exception {
    public IllegalValueException(String message) {
        super(message);
    }
    public IllegalValueException(String message, Throwable cause) {super(message, cause);}
}
